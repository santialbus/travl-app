import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/constants/firebase_constants.dart';
import '../domain/itinerary_sanitizer.dart';
import '../domain/share_id.dart';
import '../domain/shared_itinerary.dart';

class ShareRemoteDataSource {
  ShareRemoteDataSource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _trips =>
      _firestore.collection(FirebaseConstants.tripsCollection);

  CollectionReference<Map<String, dynamic>> get _days =>
      _firestore.collection(FirebaseConstants.daysCollection);

  CollectionReference<Map<String, dynamic>> get _activities =>
      _firestore.collection(FirebaseConstants.activitiesCollection);

  CollectionReference<Map<String, dynamic>> get _shared =>
      _firestore.collection(FirebaseConstants.sharedItinerariesCollection);

  CollectionReference<Map<String, dynamic>> get _tripShares =>
      _firestore.collection(FirebaseConstants.tripSharesCollection);

  Future<SharedItinerary?> getPublicItinerary(String shareId) async {
    if (!ShareId.isValid(shareId)) return null;
    final doc = await _shared.doc(shareId).get();
    if (!doc.exists || doc.data() == null) return null;
    return SharedItinerary.fromMap(doc.data()!);
  }

  Future<Map<String, dynamic>> buildSanitizedCopy(String tripId) async {
    final tripDoc = await _trips.doc(tripId).get();
    if (!tripDoc.exists || tripDoc.data() == null) {
      throw Exception('Trip not found');
    }

    final daysSnap =
        await _days.where('tripId', isEqualTo: tripId).get();
    final activitiesSnap =
        await _activities.where('tripId', isEqualTo: tripId).get();

    return ItinerarySanitizer.buildPublicCopy(
      trip: tripDoc.data()!,
      days: daysSnap.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList(),
      activities: activitiesSnap.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList(),
    );
  }

  Future<String> publish(String tripId) async {
    final uid = _requireUid();
    final tripDoc = await _trips.doc(tripId).get();
    final trip = tripDoc.data();
    if (trip == null) throw Exception('Trip not found');
    if (trip['ownerId'] != uid) {
      throw Exception('Only the trip owner can share the itinerary');
    }

    final existing = trip['shareId'] as String?;
    if (existing != null && existing.isNotEmpty) {
      await update(tripId);
      return existing;
    }

    final shareId = ShareId.generate();
    final copy = await buildSanitizedCopy(tripId);
    final payload = ItinerarySanitizer.toFirestorePayload(copy);
    final now = Timestamp.now();

    final batch = _firestore.batch();
    batch.set(_tripShares.doc(shareId), {
      'tripId': tripId,
      'ownerId': uid,
      'updatedAt': now,
    });
    batch.set(_shared.doc(shareId), payload);
    batch.update(_trips.doc(tripId), {'shareId': shareId});
    await batch.commit();
    return shareId;
  }

  Future<void> update(String tripId) async {
    final uid = _requireUid();
    final tripDoc = await _trips.doc(tripId).get();
    final trip = tripDoc.data();
    if (trip == null) throw Exception('Trip not found');
    if (trip['ownerId'] != uid) {
      throw Exception('Only the trip owner can share the itinerary');
    }

    final shareId = trip['shareId'] as String?;
    if (shareId == null || shareId.isEmpty) {
      throw Exception('Itinerary is not published');
    }

    final copy = await buildSanitizedCopy(tripId);
    final payload = ItinerarySanitizer.toFirestorePayload(copy);
    final now = Timestamp.now();

    final batch = _firestore.batch();
    batch.update(_shared.doc(shareId), payload);
    batch.update(_tripShares.doc(shareId), {'updatedAt': now});
    await batch.commit();
  }

  Future<void> disable(String tripId) async {
    final uid = _requireUid();
    final tripDoc = await _trips.doc(tripId).get();
    final trip = tripDoc.data();
    if (trip == null) throw Exception('Trip not found');
    if (trip['ownerId'] != uid) {
      throw Exception('Only the trip owner can share the itinerary');
    }

    final shareId = trip['shareId'] as String?;
    if (shareId == null || shareId.isEmpty) return;

    await deleteShareArtifacts(shareId);
    await _trips.doc(tripId).update({'shareId': FieldValue.delete()});
  }

  /// Deletes the public copy first, then the private index.
  Future<void> deleteShareArtifacts(String shareId) async {
    final sharedRef = _shared.doc(shareId);
    final indexRef = _tripShares.doc(shareId);

    final sharedDoc = await sharedRef.get();
    if (sharedDoc.exists) {
      await sharedRef.delete();
    }

    try {
      final indexDoc = await indexRef.get();
      if (indexDoc.exists) {
        await indexRef.delete();
      }
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
    }
  }

  Future<bool> isOwnShare(String shareId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;
    try {
      final doc = await _tripShares.doc(shareId).get();
      return doc.exists && doc.data()?['ownerId'] == uid;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return false;
      rethrow;
    }
  }

  CollectionReference<Map<String, dynamic>> _saved(String uid) {
    return _firestore
        .collection(FirebaseConstants.usersCollection)
        .doc(uid)
        .collection(FirebaseConstants.savedItinerariesCollection);
  }

  Future<void> saveItinerary({
    required String shareId,
    required SharedItinerary itinerary,
  }) async {
    final uid = _requireUid();
    if (await isOwnShare(shareId)) {
      throw Exception('Cannot save your own itinerary');
    }

    await _saved(uid).doc(shareId).set({
      'shareId': shareId,
      'savedAt': Timestamp.now(),
      'name': itinerary.name,
      'destination': itinerary.destination,
      'startDate': Timestamp.fromDate(itinerary.startDate),
      'endDate': Timestamp.fromDate(itinerary.endDate),
    });
  }

  Future<void> removeSavedItinerary(String shareId) async {
    final uid = _requireUid();
    await _saved(uid).doc(shareId).delete();
  }

  Future<bool> isSaved(String shareId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;
    final doc = await _saved(uid).doc(shareId).get();
    return doc.exists;
  }

  Stream<List<SavedItinerary>> watchSavedItineraries(String uid) {
    return _saved(uid).snapshots().asyncMap((snapshot) async {
      final items = snapshot.docs
          .map((doc) => SavedItinerary.fromMap(doc.id, doc.data()))
          .toList()
        ..sort((a, b) => b.savedAt.compareTo(a.savedAt));

      final withAvailability = <SavedItinerary>[];
      for (final item in items) {
        final publicDoc = await _shared.doc(item.shareId).get();
        withAvailability.add(item.copyWith(available: publicDoc.exists));
      }
      return withAvailability;
    });
  }

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Not signed in');
    return uid;
  }
}
