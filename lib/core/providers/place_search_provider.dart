import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/place_search_service.dart';

final placeSearchServiceProvider = Provider<PlaceSearchService>((ref) {
  return const NominatimPlaceSearchService();
});
