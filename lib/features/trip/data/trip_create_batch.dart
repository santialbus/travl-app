import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/firebase_constants.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/invite_code_generator.dart';
import 'models/day_model.dart';
import 'models/member_model.dart';
import 'models/trip_model.dart';

class TripCreateException implements Exception {
  const TripCreateException(this.code);

  static const String tooLong = 'trip_too_long';
  static const String batchTooLarge = 'trip_batch_too_large';
  static const String inviteCodeFailed = 'trip_invite_code_failed';

  final String code;

  @override
  String toString() => code;
}

enum TripCreateWriteType { set, update }

class TripCreateWrite {
  const TripCreateWrite({
    required this.collection,
    required this.docId,
    required this.data,
    this.type = TripCreateWriteType.set,
  });

  final String collection;
  final String docId;
  final Map<String, dynamic> data;
  final TripCreateWriteType type;
}

class TripCreatePlan {
  const TripCreatePlan({
    required this.trip,
    required this.days,
    required this.writes,
  });

  final TripModel trip;
  final List<DayModel> days;
  final List<TripCreateWrite> writes;

  int get writeCount => writes.length;
}

class TripCreateBatch {
  TripCreateBatch._();

  /// Trip + invite code + owner tripsOwned update.
  static const int reservedWrites = 3;

  static int writeCountForDays(int dayCount) => dayCount + reservedWrites;

  static void validateTripDates(DateTime startDate, DateTime endDate) {
    if (!AppDateUtils.isTripLengthAllowed(startDate, endDate)) {
      throw const TripCreateException(TripCreateException.tooLong);
    }

    final dayCount = AppDateUtils.daysBetween(startDate, endDate);
    if (writeCountForDays(dayCount) > AppConstants.maxFirestoreBatchWrites) {
      throw const TripCreateException(TripCreateException.batchTooLarge);
    }
  }

  static TripCreatePlan build({
    required String tripId,
    required String inviteCode,
    required String name,
    required String destination,
    String? countryCode,
    required DateTime startDate,
    required DateTime endDate,
    required String ownerId,
    required DateTime createdAt,
    required String Function() nextDayId,
  }) {
    validateTripDates(startDate, endDate);

    final trip = TripModel(
      id: tripId,
      name: name,
      destination: destination,
      countryCode: countryCode,
      startDate: startDate,
      endDate: endDate,
      ownerId: ownerId,
      members: [
        MemberModel(
          userId: ownerId,
          role: 'host',
          joinedAt: createdAt,
        ),
      ],
      inviteCode: inviteCode,
      createdAt: createdAt,
    );

    final calendarDays =
        AppDateUtils.generateTripDays(trip.startDate, trip.endDate);
    final days = <DayModel>[
      for (var i = 0; i < calendarDays.length; i++)
        DayModel(
          id: nextDayId(),
          tripId: trip.id,
          date: calendarDays[i],
          title: AppDateUtils.getDayTitle(i + 1),
          dayNumber: i + 1,
        ),
    ];

    final writes = <TripCreateWrite>[
      TripCreateWrite(
        collection: FirebaseConstants.tripsCollection,
        docId: trip.id,
        data: trip.toFirestore(),
      ),
      TripCreateWrite(
        collection: FirebaseConstants.inviteCodesCollection,
        docId: inviteCode,
        data: {'tripId': trip.id},
      ),
      for (final day in days)
        TripCreateWrite(
          collection: FirebaseConstants.daysCollection,
          docId: day.id,
          data: day.toFirestore(),
        ),
      TripCreateWrite(
        collection: FirebaseConstants.usersCollection,
        docId: ownerId,
        type: TripCreateWriteType.update,
        data: {
          FirebaseConstants.userTripsOwnedField:
              FieldValue.arrayUnion([trip.id]),
        },
      ),
    ];

    if (writes.length > AppConstants.maxFirestoreBatchWrites) {
      throw const TripCreateException(TripCreateException.batchTooLarge);
    }

    return TripCreatePlan(trip: trip, days: days, writes: writes);
  }

  static Future<String> allocateInviteCode({
    required Future<bool> Function(String code) isTaken,
    String Function()? generate,
    int maxAttempts = AppConstants.inviteCodeCreateAttempts,
  }) async {
    final nextCode = generate ?? InviteCodeGenerator.generate;

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final code = nextCode();
      if (!await isTaken(code)) {
        return code;
      }
    }

    throw const TripCreateException(TripCreateException.inviteCodeFailed);
  }
}

/// Builds a plan with fresh ids. Used by the remote datasource.
TripCreatePlan buildTripCreatePlan({
  required Uuid uuid,
  required String inviteCode,
  required String name,
  required String destination,
  String? countryCode,
  required DateTime startDate,
  required DateTime endDate,
  required String ownerId,
  DateTime? createdAt,
}) {
  return TripCreateBatch.build(
    tripId: uuid.v4(),
    inviteCode: inviteCode,
    name: name,
    destination: destination,
    countryCode: countryCode,
    startDate: startDate,
    endDate: endDate,
    ownerId: ownerId,
    createdAt: createdAt ?? DateTime.now(),
    nextDayId: uuid.v4,
  );
}
