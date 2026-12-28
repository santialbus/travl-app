import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/activity_model.dart';
import '../../domain/entities/activity_entity.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/utils/maps_urls.dart';

class ActivityRemoteDataSource {
  final FirebaseFirestore _firestore;
  final Uuid _uuid;

  ActivityRemoteDataSource({
    FirebaseFirestore? firestore,
    Uuid? uuid,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _uuid = uuid ?? const Uuid();

  // Get activities for a day
  Stream<List<ActivityModel>> getDayActivities(String dayId) {
    // Las reglas exigen filtrar por tripId: se toma del propio día.
    return Stream.fromFuture(_firestore
            .collection(FirebaseConstants.daysCollection)
            .doc(dayId)
            .get())
        .asyncExpand((day) => _dayQuery(day.data()!['tripId'] as String, dayId)
            .snapshots()
            .map((snapshot) => snapshot.docs
                .map((doc) => ActivityModel.fromFirestore(doc))
                .toList()
              ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex))));
  }

  Query<Map<String, dynamic>> _dayQuery(String tripId, String dayId) {
    return _firestore
        .collection(FirebaseConstants.activitiesCollection)
        .where('tripId', isEqualTo: tripId)
        .where('dayId', isEqualTo: dayId);
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _dayDocs(
    String tripId,
    String dayId,
  ) async {
    final snapshot = await _dayQuery(tripId, dayId).get();
    return snapshot.docs.toList()
      ..sort((a, b) => (a.data()['orderIndex'] as num? ?? 0)
          .compareTo(b.data()['orderIndex'] as num? ?? 0));
  }

  // Get all activities for a trip
  Stream<List<ActivityModel>> getTripActivities(String tripId) {
    return _firestore
        .collection(FirebaseConstants.activitiesCollection)
        .where('tripId', isEqualTo: tripId)
        .orderBy('orderIndex')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ActivityModel.fromFirestore(doc))
          .toList();
    });
  }

  Future<ActivityModel> createActivity({
    required String tripId,
    required String dayId,
    required String title,
    required ActivityType type,
    String? description,
    DateTime? time,
    String? locationName,
    double? latitude,
    double? longitude,
    required String createdBy,
    // ✅ Nuevos campos
    String? flightNumber,
    String? trainNumber,
    String? transportCompany,
    String? bookingReference,
  }) async {
    try {
      final activityId = _uuid.v4();

      final existingActivities = await _dayDocs(tripId, dayId);

      final orderIndex = existingActivities.length;

      final mapsUrl = MapsUrls.hasMapTarget(
        locationName: locationName,
        latitude: latitude,
        longitude: longitude,
      )
          ? MapsUrls.googleMapsSearch(
              query: locationName,
              latitude: latitude,
              longitude: longitude,
            )
          : null;

      final activity = ActivityModel(
        id: activityId,
        tripId: tripId,
        dayId: dayId,
        title: title,
        type: type,
        description: description,
        time: time,
        locationName: locationName,
        latitude: latitude,
        longitude: longitude,
        mapsUrl: mapsUrl,
        isCompleted: false,
        orderIndex: orderIndex,
        createdBy: createdBy,
        createdAt: DateTime.now(),
        flightNumber: flightNumber,
        trainNumber: trainNumber,
        transportCompany: transportCompany,
        bookingReference: bookingReference,
      );

      await _firestore
          .collection(FirebaseConstants.activitiesCollection)
          .doc(activityId)
          .set(activity.toFirestore());

      return activity;
    } catch (e) {
      throw Exception('Failed to create activity: $e');
    }
  }

  Future<void> updateActivity({
    required String activityId,
    required String title,
    required ActivityType type,
    String? description,
    DateTime? time,
    String? locationName,
    double? latitude,
    double? longitude,
    // ✅ Nuevos campos
    String? flightNumber,
    String? trainNumber,
    String? transportCompany,
    String? bookingReference,
  }) async {
    try {
      final activityRef = _firestore
          .collection(FirebaseConstants.activitiesCollection)
          .doc(activityId);
      final activityDoc = await activityRef.get();

      if (!activityDoc.exists) {
        throw Exception('Activity not found');
      }

      final mapsUrl = MapsUrls.hasMapTarget(
        locationName: locationName,
        latitude: latitude,
        longitude: longitude,
      )
          ? MapsUrls.googleMapsSearch(
              query: locationName,
              latitude: latitude,
              longitude: longitude,
            )
          : null;

      await activityRef.update({
        'title': title,
        'type': type.value,
        'description': description,
        'time': time != null ? Timestamp.fromDate(time) : null,
        'locationName': locationName,
        'latitude': latitude,
        'longitude': longitude,
        'mapsUrl': mapsUrl,
        'flightNumber': flightNumber,
        'trainNumber': trainNumber,
        'transportCompany': transportCompany,
        'bookingReference': bookingReference,
      });
    } catch (e) {
      throw Exception('Failed to update activity: $e');
    }
  }

  // Toggle activity completion
  Future<void> toggleActivityCompletion(
      String activityId, bool isCompleted) async {
    try {
      await _firestore
          .collection(FirebaseConstants.activitiesCollection)
          .doc(activityId)
          .update({'isCompleted': isCompleted});
    } catch (e) {
      throw Exception('Failed to toggle activity: $e');
    }
  }

  Future<void> deleteActivity(String activityId) async {
    try {
      final activityRef = _firestore
          .collection(FirebaseConstants.activitiesCollection)
          .doc(activityId);

      final activityDoc = await activityRef.get();

      if (!activityDoc.exists) {
        throw Exception('Activity not found');
      }

      final activity = ActivityModel.fromFirestore(activityDoc);

      final remainingActivities =
          await _dayDocs(activity.tripId, activity.dayId);

      final remainingDocs =
          remainingActivities.where((doc) => doc.id != activityId).toList();

      final batch = _firestore.batch();

      batch.delete(activityRef);

      for (int i = 0; i < remainingDocs.length; i++) {
        batch.update(remainingDocs[i].reference, {'orderIndex': i});
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete activity: $e');
    }
  }

  // Reorder activities
  Future<void> reorderActivities(List<ActivityModel> activities) async {
    try {
      final batch = _firestore.batch();

      for (int i = 0; i < activities.length; i++) {
        final activityRef = _firestore
            .collection(FirebaseConstants.activitiesCollection)
            .doc(activities[i].id);

        batch.update(activityRef, {'orderIndex': i});
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to reorder activities: $e');
    }
  }

  // Reordenar actividades dentro de un día
  Future<void> reorderActivitiesInDay(
    String dayId,
    List<String> activityIds,
  ) async {
    try {
      final batch = _firestore.batch();

      for (int i = 0; i < activityIds.length; i++) {
        final ref = _firestore
            .collection(FirebaseConstants.activitiesCollection)
            .doc(activityIds[i]);
        batch.update(ref, {'orderIndex': i});
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to reorder activities: $e');
    }
  }

  Future<void> moveActivityToDay(
    String activityId,
    String newDayId,
    int newOrderIndex,
  ) async {
    try {
      final activityRef = _firestore
          .collection(FirebaseConstants.activitiesCollection)
          .doc(activityId);

      final activityDoc = await activityRef.get();

      if (!activityDoc.exists) {
        throw Exception('Activity not found');
      }

      final activity = ActivityModel.fromFirestore(activityDoc);
      final oldDayId = activity.dayId;

      if (oldDayId == newDayId) return;

      final oldDayActivities = await _dayDocs(activity.tripId, oldDayId);

      final newDayActivities = await _dayDocs(activity.tripId, newDayId);

      final batch = _firestore.batch();

      final remainingOldActivities =
          oldDayActivities.where((doc) => doc.id != activityId).toList();

      for (int i = 0; i < remainingOldActivities.length; i++) {
        batch.update(
          remainingOldActivities[i].reference,
          {'orderIndex': i},
        );
      }

      final targetActivities =
          List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
        newDayActivities,
      );

      final insertIndex = newOrderIndex.clamp(0, targetActivities.length);

      for (int i = 0; i < targetActivities.length; i++) {
        final orderIndex = i >= insertIndex ? i + 1 : i;

        batch.update(
          targetActivities[i].reference,
          {'orderIndex': orderIndex},
        );
      }

      batch.update(activityRef, {
        'dayId': newDayId,
        'orderIndex': insertIndex,
      });

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to move activity to day: $e');
    }
  }
}
