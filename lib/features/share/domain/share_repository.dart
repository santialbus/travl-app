import 'shared_itinerary.dart';

abstract class ShareRepository {
  Future<SharedItinerary?> getPublicItinerary(String shareId);

  Future<Map<String, dynamic>> buildSanitizedCopy(String tripId);

  Future<String> publish(String tripId);

  Future<void> update(String tripId);

  Future<void> disable(String tripId);

  Future<void> deleteShareArtifacts(String shareId);

  Future<bool> isOwnShare(String shareId);

  Future<void> saveItinerary({
    required String shareId,
    required SharedItinerary itinerary,
  });

  Future<void> removeSavedItinerary(String shareId);

  Future<bool> isSaved(String shareId);

  Stream<List<SavedItinerary>> watchSavedItineraries(String uid);
}
