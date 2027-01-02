import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/trip_model.dart';
import '../models/day_model.dart';
import '../models/member_model.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/utils/invite_code_generator.dart';
import '../../../../core/utils/date_utils.dart';

class TripRemoteDataSource {
  final FirebaseFirestore _firestore;
  final Uuid _uuid;

  TripRemoteDataSource({
    FirebaseFirestore? firestore,
    Uuid? uuid,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _uuid = uuid ?? const Uuid();

  // Create trip
  Future<TripModel> createTrip({
    required String name,
    required String destination,
    String? countryCode,
    required DateTime startDate,
    required DateTime endDate,
    required String ownerId,
  }) async {
    try {
      final tripId = _uuid.v4();
      final inviteCode = InviteCodeGenerator.generate();

      final trip = TripModel(
        id: tripId,
        name: name,
        destination: destination,
        countryCode: countryCode,
        startDate: startDate,
        endDate: endDate,
        ownerId: ownerId,
        members: [MemberModel.host(ownerId)],
        inviteCode: inviteCode,
        createdAt: DateTime.now(),
      );

      // Save trip to Firestore
      await _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(tripId)
          .set(trip.toFirestore());

      await _firestore.collection('inviteCodes').doc(inviteCode).set({
        'tripId': tripId,
      });

      // Generate days
      await _generateDaysForTrip(trip);

      // Update user's tripsOwned
      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(ownerId)
          .update({
        FirebaseConstants.userTripsOwnedField: FieldValue.arrayUnion([tripId]),
      });

      return trip;
    } catch (e) {
      throw Exception('Failed to create trip: $e');
    }
  }

  // Generate days for trip
  Future<void> _generateDaysForTrip(TripModel trip) async {
    final days = AppDateUtils.generateTripDays(trip.startDate, trip.endDate);

    final batch = _firestore.batch();

    for (int i = 0; i < days.length; i++) {
      final dayId = _uuid.v4();
      final day = DayModel(
        id: dayId,
        tripId: trip.id,
        date: days[i],
        title: AppDateUtils.getDayTitle(i + 1),
        dayNumber: i + 1,
      );

      final dayRef =
          _firestore.collection(FirebaseConstants.daysCollection).doc(dayId);

      batch.set(dayRef, day.toFirestore());
    }

    await batch.commit();
  }

  // Get user trips
  Stream<List<TripModel>> getUserTrips(String userId) {
    return _firestore
        .collection(FirebaseConstants.tripsCollection)
        .where('memberIds', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      final trips =
          snapshot.docs.map((doc) => TripModel.fromFirestore(doc)).toList();
      // Más recientes primero
      trips.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return trips;
    });
  }

  // Get single trip
  Future<TripModel> getTrip(String tripId) async {
    try {
      final doc = await _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(tripId)
          .get();

      if (!doc.exists) {
        throw Exception('Trip not found');
      }

      return TripModel.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get trip: $e');
    }
  }

  // Get trip stream
  Stream<TripModel> getTripStream(String tripId) {
    return _firestore
        .collection(FirebaseConstants.tripsCollection)
        .doc(tripId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) {
        throw Exception('Trip not found');
      }
      return TripModel.fromFirestore(doc);
    });
  }

  // Join trip by invite code
  Future<TripModel> joinTripByCode(String inviteCode, String userId) async {
    try {
      final normalizedCode = InviteCodeGenerator.normalize(inviteCode);
      final code =
          await _firestore.collection('inviteCodes').doc(normalizedCode).get();
      if (!code.exists) throw Exception('Invalid invite code');

      final tripRef = _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(code.data()!['tripId'] as String);

      // Las reglas solo dejan leer el viaje a sus miembros.
      try {
        final current = TripModel.fromFirestore(await tripRef.get());
        if (current.isMember(userId)) return current;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
      }

      await tripRef.update({
        FirebaseConstants.tripMembersField: FieldValue.arrayUnion([
          MemberModel.member(userId).toMap(),
        ]),
        'memberIds': FieldValue.arrayUnion([userId]),
        // Demuestra a las reglas que se conoce el código.
        'joinCode': '$normalizedCode:$userId',
      });
      final trip = TripModel.fromFirestore(await tripRef.get());

      // Update user's tripsJoined
      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(userId)
          .update({
        FirebaseConstants.userTripsJoinedField:
            FieldValue.arrayUnion([trip.id]),
      });

      return trip;
    } catch (e) {
      throw Exception('Failed to join trip: $e');
    }
  }

  // Get trip days
  Stream<List<DayModel>> getTripDays(String tripId) {
    return _firestore
        .collection(FirebaseConstants.daysCollection)
        .where('tripId', isEqualTo: tripId)
        .orderBy('dayNumber')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => DayModel.fromFirestore(doc)).toList();
    });
  }

  // Update trip
  Future<void> updateTrip({
    required String tripId,
    required String name,
    required String destination,
    String? countryCode,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      await _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(tripId)
          .update({
        FirebaseConstants.tripNameField: name,
        FirebaseConstants.tripDestinationField: destination,
        if (countryCode != null)
          FirebaseConstants.tripCountryCodeField: countryCode,
        FirebaseConstants.tripStartDateField: Timestamp.fromDate(startDate),
        FirebaseConstants.tripEndDateField: Timestamp.fromDate(endDate),
      });
    } catch (e) {
      throw Exception('Failed to update trip: $e');
    }
  }

  /// Persists only `countryCode`. Members are allowed to do this by
  /// `setsCountry()` in firestore.rules.
  Future<void> setTripCountryCode({
    required String tripId,
    required String countryCode,
  }) async {
    try {
      await _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(tripId)
          .update({
        FirebaseConstants.tripCountryCodeField: countryCode,
      });
    } catch (e) {
      throw Exception('Failed to set trip country code: $e');
    }
  }

  // Delete trip
  Future<void> deleteTrip(String tripId) async {
    try {
      final tripRef =
          _firestore.collection(FirebaseConstants.tripsCollection).doc(tripId);
      final tripDoc = await tripRef.get();

      if (!tripDoc.exists) {
        throw Exception('Trip not found');
      }

      final trip = TripModel.fromFirestore(tripDoc);

      // Primero la copia pública y el índice privado, mientras el viaje
      // sigue existiendo para que las reglas autoricen el borrado.
      final shareId = trip.shareId?.trim() ?? '';
      if (shareId.isNotEmpty) {
        final sharedRef = _firestore
            .collection(FirebaseConstants.sharedItinerariesCollection)
            .doc(shareId);
        final sharedDoc = await sharedRef.get();
        if (sharedDoc.exists) {
          await sharedRef.delete();
        }
        final indexRef = _firestore
            .collection(FirebaseConstants.tripSharesCollection)
            .doc(shareId);
        final indexDoc = await indexRef.get();
        if (indexDoc.exists) {
          await indexRef.delete();
        }
      }

      final refsToDelete = <DocumentReference>[
        ...await _documentRefsForTrip(
          FirebaseConstants.daysCollection,
          tripId,
        ),
        ...await _documentRefsForTrip(
          FirebaseConstants.activitiesCollection,
          tripId,
        ),
        ...await _documentRefsForTrip(
          FirebaseConstants.expensesCollection,
          tripId,
        ),
        ...await _documentRefsForTrip(
          FirebaseConstants.checklistCollection,
          tripId,
        ),
        ...await _documentRefsForTrip(
          FirebaseConstants.settlementsCollection,
          tripId,
        ),
      ];

      // Las reglas consultan el viaje para autorizar el resto:
      // se borra después de sus documentos.
      await _commitDeletes(refsToDelete);

      final inviteCode = trip.inviteCode.trim();
      if (inviteCode.isNotEmpty) {
        final inviteRef = _firestore.collection('inviteCodes').doc(inviteCode);
        final inviteDoc = await inviteRef.get();
        if (inviteDoc.exists) {
          await inviteRef.delete();
        }
      }

      await tripRef.delete();
      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(trip.ownerId)
          .update({
        FirebaseConstants.userTripsOwnedField: FieldValue.arrayRemove([tripId]),
      });
    } catch (e) {
      throw Exception('Failed to delete trip: $e');
    }
  }

  Future<List<DocumentReference>> _documentRefsForTrip(
    String collection,
    String tripId,
  ) async {
    final snapshot = await _firestore
        .collection(collection)
        .where('tripId', isEqualTo: tripId)
        .get();

    return snapshot.docs.map((doc) => doc.reference).toList();
  }

  Future<void> _commitDeletes(List<DocumentReference> refs) async {
    const chunkSize = 450;

    for (var i = 0; i < refs.length; i += chunkSize) {
      final batch = _firestore.batch();
      final chunk = refs.skip(i).take(chunkSize);

      for (final ref in chunk) {
        batch.delete(ref);
      }

      await batch.commit();
    }
  }

  Future<void> leaveTrip(String tripId, String userId) async {
    try {
      final tripDoc = await _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(tripId)
          .get();

      if (!tripDoc.exists) throw Exception('Trip not found');

      final trip = TripModel.fromFirestore(tripDoc);

      if (trip.ownerId == userId || trip.isOwner(userId)) {
        throw Exception('The host cannot leave the trip');
      }

      final data = tripDoc.data()!;
      final members = List<Map<String, dynamic>>.from(
        (data[FirebaseConstants.tripMembersField] as List).map(
          (m) => Map<String, dynamic>.from(m),
        ),
      );

      members.removeWhere((m) => m['userId'] == userId);

      final remainingCohostIds = members
          .where((m) => m['role'] == 'cohost')
          .map((m) => m['userId'] as String)
          .toList();

      final tripUpdate = <String, dynamic>{
        FirebaseConstants.tripMembersField: members,
        'memberIds': FieldValue.arrayRemove([userId]),
      };
      if (data.containsKey(FirebaseConstants.tripCohostIdsField)) {
        tripUpdate[FirebaseConstants.tripCohostIdsField] = remainingCohostIds;
      }

      final batch = _firestore.batch();

      batch.update(
        _firestore.collection(FirebaseConstants.tripsCollection).doc(tripId),
        tripUpdate,
      );

      batch.update(
        _firestore.collection(FirebaseConstants.usersCollection).doc(userId),
        {
          FirebaseConstants.userTripsJoinedField:
              FieldValue.arrayRemove([tripId]),
        },
      );

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to leave trip: $e');
    }
  }

  Future<void> updateMemberRole({
    required String tripId,
    required String userId,
    required String newRole, // 'cohost' | 'member'
  }) async {
    try {
      final tripDoc = await _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(tripId)
          .get();

      if (!tripDoc.exists) throw Exception('Trip not found');

      final data = tripDoc.data()!;
      final members = (data[FirebaseConstants.tripMembersField] as List)
          .map((m) => MemberModel.fromMap(m as Map<String, dynamic>))
          .toList();

      final updatedMembers = members.map((member) {
        if (member.userId == userId) {
          return MemberModel(
            userId: member.userId,
            role: newRole,
            joinedAt: member.joinedAt,
          );
        }
        return member;
      }).toList();

      await _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(tripId)
          .update({
        FirebaseConstants.tripMembersField:
            updatedMembers.map((m) => m.toMap()).toList(),
        FirebaseConstants.tripCohostIdsField: updatedMembers
            .where((m) => m.role == 'cohost')
            .map((m) => m.userId)
            .toList(),
      });
    } catch (e) {
      throw Exception('Failed to update member role: $e');
    }
  }
}
