import '../domain/share_repository.dart';
import '../domain/shared_itinerary.dart';
import 'share_remote_datasource.dart';

class ShareRepositoryImpl implements ShareRepository {
  ShareRepositoryImpl(this._dataSource);

  final ShareRemoteDataSource _dataSource;

  @override
  Future<SharedItinerary?> getPublicItinerary(String shareId) {
    return _dataSource.getPublicItinerary(shareId);
  }

  @override
  Future<Map<String, dynamic>> buildSanitizedCopy(String tripId) {
    return _dataSource.buildSanitizedCopy(tripId);
  }

  @override
  Future<String> publish(String tripId) => _dataSource.publish(tripId);

  @override
  Future<void> update(String tripId) => _dataSource.update(tripId);

  @override
  Future<void> disable(String tripId) => _dataSource.disable(tripId);

  @override
  Future<void> deleteShareArtifacts(String shareId) {
    return _dataSource.deleteShareArtifacts(shareId);
  }

  @override
  Future<bool> isOwnShare(String shareId) => _dataSource.isOwnShare(shareId);

  @override
  Future<void> saveItinerary({
    required String shareId,
    required SharedItinerary itinerary,
  }) {
    return _dataSource.saveItinerary(shareId: shareId, itinerary: itinerary);
  }

  @override
  Future<void> removeSavedItinerary(String shareId) {
    return _dataSource.removeSavedItinerary(shareId);
  }

  @override
  Future<bool> isSaved(String shareId) => _dataSource.isSaved(shareId);

  @override
  Stream<List<SavedItinerary>> watchSavedItineraries(String uid) {
    return _dataSource.watchSavedItineraries(uid);
  }
}
