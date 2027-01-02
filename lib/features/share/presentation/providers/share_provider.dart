import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/share_remote_datasource.dart';
import '../../data/share_repository_impl.dart';
import '../../domain/share_repository.dart';
import '../../domain/shared_itinerary.dart';

final shareDataSourceProvider = Provider<ShareRemoteDataSource>((ref) {
  return ShareRemoteDataSource();
});

final shareRepositoryProvider = Provider<ShareRepository>((ref) {
  return ShareRepositoryImpl(ref.watch(shareDataSourceProvider));
});

final publicItineraryProvider =
    FutureProvider.autoDispose.family<SharedItinerary?, String>((ref, shareId) {
  return ref.watch(shareRepositoryProvider).getPublicItinerary(shareId);
});

final sanitizedPreviewProvider = FutureProvider.autoDispose
    .family<SharedItinerary, String>((ref, tripId) async {
  final copy =
      await ref.watch(shareRepositoryProvider).buildSanitizedCopy(tripId);
  return SharedItinerary.fromMap(copy);
});

final savedItinerariesProvider = StreamProvider.autoDispose
    .family<List<SavedItinerary>, String>((ref, userId) {
  return ref.watch(shareRepositoryProvider).watchSavedItineraries(userId);
});

final isOwnShareProvider =
    FutureProvider.autoDispose.family<bool, String>((ref, shareId) {
  return ref.watch(shareRepositoryProvider).isOwnShare(shareId);
});

final isSavedItineraryProvider =
    FutureProvider.autoDispose.family<bool, String>((ref, shareId) {
  return ref.watch(shareRepositoryProvider).isSaved(shareId);
});

class ShareController extends StateNotifier<AsyncValue<void>> {
  ShareController(this._repository) : super(const AsyncValue.data(null));

  final ShareRepository _repository;

  Future<String?> publish(String tripId) async {
    state = const AsyncValue.loading();
    try {
      final shareId = await _repository.publish(tripId);
      state = const AsyncValue.data(null);
      return shareId;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  Future<bool> update(String tripId) async {
    state = const AsyncValue.loading();
    try {
      await _repository.update(tripId);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> disable(String tripId) async {
    state = const AsyncValue.loading();
    try {
      await _repository.disable(tripId);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> save({
    required String shareId,
    required SharedItinerary itinerary,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.saveItinerary(shareId: shareId, itinerary: itinerary);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> removeSaved(String shareId) async {
    state = const AsyncValue.loading();
    try {
      await _repository.removeSavedItinerary(shareId);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final shareControllerProvider =
    StateNotifierProvider<ShareController, AsyncValue<void>>((ref) {
  return ShareController(ref.watch(shareRepositoryProvider));
});
