import 'geocoding_service.dart';

/// Looks up place suggestions. Production uses Nominatim; tests inject a fake.
abstract class PlaceSearchService {
  Future<List<GeocodingResult>> search(String query);
}

class NominatimPlaceSearchService implements PlaceSearchService {
  const NominatimPlaceSearchService();

  @override
  Future<List<GeocodingResult>> search(String query) {
    return GeocodingService.searchPlaces(query);
  }
}

/// Like [NominatimPlaceSearchService] but limited to cities and regions.
class NominatimCitySearchService implements PlaceSearchService {
  const NominatimCitySearchService();

  @override
  Future<List<GeocodingResult>> search(String query) {
    return GeocodingService.searchPlaces(query, citiesOnly: true);
  }
}
