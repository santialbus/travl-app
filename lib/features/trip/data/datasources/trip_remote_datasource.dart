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

      final dayRef = _firestore
          .collection(FirebaseConstants.daysCollection)
          .doc(dayId);

      batch.set(dayRef, day.toFirestore());
    }

    await batch.commit();
  }

  // Get user trips
  Stream<List<TripModel>> getUserTrips(String userId) {
    // Primero obtenemos los IDs de trips del usuario
    return _firestore
        .collection(FirebaseConstants.usersCollection)
        .doc(userId)
        .snapshots()
        .asyncMap((userDoc) async {
      if (!userDoc.exists) return <TripModel>[];

      final userData = userDoc.data()!;
      final tripsOwned = List<String>.from(
        userData[FirebaseConstants.userTripsOwnedField] ?? [],
      );
      final tripsJoined = List<String>.from(
        userData[FirebaseConstants.userTripsJoinedField] ?? [],
      );

      // Combinar ambas listas y eliminar duplicados
      final allTripIds = {...tripsOwned, ...tripsJoined}.toList();

      if (allTripIds.isEmpty) return <TripModel>[];

      // Obtener todos los trips
      // Firestore tiene límite de 10 items en 'whereIn', así que dividimos si es necesario
      final trips = <TripModel>[];

      // Procesar en chunks de 10
      for (int i = 0; i < allTripIds.length; i += 10) {
        final chunk = allTripIds.skip(i).take(10).toList();

        final snapshot = await _firestore
            .collection(FirebaseConstants.tripsCollection)
            .where(FieldPath.documentId, whereIn: chunk)
            .get();

        trips.addAll(
          snapshot.docs.map((doc) => TripModel.fromFirestore(doc)),
        );
      }

      // Ordenar por fecha de creación (más recientes primero)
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
      // Find trip with invite code
      final querySnapshot = await _firestore
          .collection(FirebaseConstants.tripsCollection)
          .where(FirebaseConstants.tripInviteCodeField, isEqualTo: inviteCode)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        throw Exception('Invalid invite code');
      }

      final tripDoc = querySnapshot.docs.first;
      final trip = TripModel.fromFirestore(tripDoc);

      // Check if already a member
      if (trip.isMember(userId)) {
        return trip;
      }

      // Add user as member
      final newMember = MemberModel.member(userId);

      await _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(trip.id)
          .update({
        FirebaseConstants.tripMembersField: FieldValue.arrayUnion([
          newMember.toMap(),
        ]),
      });

      // Update user's tripsJoined
      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(userId)
          .update({
        FirebaseConstants.userTripsJoinedField: FieldValue.arrayUnion([trip.id]),
      });

      return trip.copyWith(
        members: [...trip.members, newMember],
      );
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
      return snapshot.docs
          .map((doc) => DayModel.fromFirestore(doc))
          .toList();
    });
  }

  // Update trip
  Future<void> updateTrip({
    required String tripId,
    required String name,
    required String destination,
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
        FirebaseConstants.tripStartDateField: Timestamp.fromDate(startDate),
        FirebaseConstants.tripEndDateField: Timestamp.fromDate(endDate),
      });
    } catch (e) {
      throw Exception('Failed to update trip: $e');
    }
  }

  // Delete trip
  Future<void> deleteTrip(String tripId) async {
    try {
      final tripRef = _firestore
          .collection(FirebaseConstants.tripsCollection)
          .doc(tripId);
      final tripDoc = await tripRef.get();

      if (!tripDoc.exists) {
        throw Exception('Trip not found');
      }

      final trip = TripModel.fromFirestore(tripDoc);
      final userIds = <String>{
        trip.ownerId,
        ...trip.members.map((member) => member.userId),
      };

      final refsToDelete = <DocumentReference>[
        tripRef,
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

      await _commitDeletes(refsToDelete);
      await _removeTripReferencesFromUsers(tripId, userIds);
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

  Future<void> _removeTripReferencesFromUsers(
    String tripId,
    Set<String> userIds,
  ) async {
    const chunkSize = 450;
    final ids = userIds.toList();

    for (var i = 0; i < ids.length; i += chunkSize) {
      final batch = _firestore.batch();
      final chunk = ids.skip(i).take(chunkSize);

      for (final userId in chunk) {
        final userRef =
            _firestore.collection(FirebaseConstants.usersCollection).doc(userId);
        final userDoc = await userRef.get();
        if (!userDoc.exists) continue;

        batch.update(
          userRef,
          {
            FirebaseConstants.userTripsOwnedField:
                FieldValue.arrayRemove([tripId]),
            FirebaseConstants.userTripsJoinedField:
                FieldValue.arrayRemove([tripId]),
          },
        );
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

      final batch = _firestore.batch();

      batch.update(
        _firestore.collection(FirebaseConstants.tripsCollection).doc(tripId),
        {FirebaseConstants.tripMembersField: members},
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
      });
    } catch (e) {
      throw Exception('Failed to update member role: $e');
    }
  }
}