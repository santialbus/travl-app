import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/constants/app_constants.dart';
import 'package:travl/core/constants/firebase_constants.dart';
import 'package:travl/core/utils/date_utils.dart';
import 'package:travl/features/trip/data/trip_create_batch.dart';

void main() {
  final createdAt = DateTime.utc(2026, 6, 1, 12);
  var daySeq = 0;

  String nextDayId() => 'day-${daySeq++}';

  TripCreatePlan buildPlan({
    DateTime? start,
    DateTime? end,
    String inviteCode = 'TRVL-ABC123',
  }) {
    daySeq = 0;
    return TripCreateBatch.build(
      tripId: 'trip-1',
      inviteCode: inviteCode,
      name: 'Lisbon',
      destination: 'Lisbon',
      startDate: start ?? DateTime(2026, 6, 1),
      endDate: end ?? DateTime(2026, 6, 3),
      ownerId: 'user-1',
      createdAt: createdAt,
      nextDayId: nextDayId,
    );
  }

  group('validateTripDates', () {
    test('allows a 365-day inclusive trip', () {
      final start = DateTime(2026, 1, 1);
      final end = start.add(const Duration(days: 364));
      expect(AppDateUtils.daysBetween(start, end), 365);
      expect(
          () => TripCreateBatch.validateTripDates(start, end), returnsNormally);
    });

    test('rejects a trip longer than 365 days', () {
      final start = DateTime(2026, 1, 1);
      final end = start.add(const Duration(days: 365));
      expect(AppDateUtils.daysBetween(start, end), 366);
      expect(
        () => TripCreateBatch.validateTripDates(start, end),
        throwsA(
          isA<TripCreateException>().having(
            (e) => e.code,
            'code',
            TripCreateException.tooLong,
          ),
        ),
      );
    });

    test('rejects an inverted date range', () {
      expect(
        () => TripCreateBatch.validateTripDates(
          DateTime(2026, 6, 3),
          DateTime(2026, 6, 1),
        ),
        throwsA(isA<TripCreateException>()),
      );
    });

    test('a 365-day trip stays under the 500-write batch limit', () {
      expect(
        TripCreateBatch.writeCountForDays(AppConstants.maxTripDays),
        lessThanOrEqualTo(AppConstants.maxFirestoreBatchWrites),
      );
      expect(TripCreateBatch.writeCountForDays(498), 501);
    });
  });

  group('build', () {
    test('writes trip, invite code, every day and tripsOwned in one plan', () {
      final plan = buildPlan();

      expect(plan.days, hasLength(3));
      expect(plan.writeCount, 6);
      expect(
        plan.writes.map((w) => '${w.collection}/${w.docId}').toList(),
        [
          '${FirebaseConstants.tripsCollection}/trip-1',
          '${FirebaseConstants.inviteCodesCollection}/TRVL-ABC123',
          '${FirebaseConstants.daysCollection}/day-0',
          '${FirebaseConstants.daysCollection}/day-1',
          '${FirebaseConstants.daysCollection}/day-2',
          '${FirebaseConstants.usersCollection}/user-1',
        ],
      );

      expect(plan.writes.first.data['inviteCode'], 'TRVL-ABC123');
      expect(plan.writes.first.data['ownerId'], 'user-1');
      expect(plan.writes[1].data, {'tripId': 'trip-1'});
      expect(plan.writes[2].data['dayNumber'], 1);
      expect(plan.writes[4].data['dayNumber'], 3);
      expect(plan.writes.last.type, TripCreateWriteType.update);
      expect(
        plan.writes.last.data[FirebaseConstants.userTripsOwnedField],
        isA<FieldValue>(),
      );
    });

    test('builds one write per inclusive calendar day', () {
      final start = DateTime(2026, 1, 1);
      final plan = buildPlan(
        start: start,
        end: start.add(const Duration(days: 364)),
      );

      expect(plan.days, hasLength(365));
      expect(plan.writeCount, 368);
    });
  });

  group('allocateInviteCode', () {
    test('returns the first unused code', () async {
      final generated = <String>['TRVL-AAAAAA', 'TRVL-BBBBBB'];
      var index = 0;

      final code = await TripCreateBatch.allocateInviteCode(
        generate: () => generated[index++],
        isTaken: (code) async => code == 'TRVL-AAAAAA',
      );

      expect(code, 'TRVL-BBBBBB');
      expect(index, 2);
    });

    test('retries up to 5 times when codes already exist', () async {
      var attempts = 0;

      await expectLater(
        TripCreateBatch.allocateInviteCode(
          generate: () {
            attempts++;
            return 'TRVL-TAKEN$attempts';
          },
          isTaken: (_) async => true,
        ),
        throwsA(
          isA<TripCreateException>().having(
            (e) => e.code,
            'code',
            TripCreateException.inviteCodeFailed,
          ),
        ),
      );
      expect(attempts, AppConstants.inviteCodeCreateAttempts);
    });

    test('succeeds on the fifth unused code', () async {
      var attempts = 0;

      final code = await TripCreateBatch.allocateInviteCode(
        generate: () {
          attempts++;
          return 'TRVL-CODE$attempts';
        },
        isTaken: (code) async => code != 'TRVL-CODE5',
      );

      expect(code, 'TRVL-CODE5');
      expect(attempts, 5);
    });
  });
}
