import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/services/geocoding_service.dart';

void main() {
  test('parseSearchResults maps Nominatim payloads', () {
    final results = GeocodingService.parseSearchResults([
      {
        'lat': '35.7148',
        'lon': '139.7967',
        'display_name': 'Senso-ji, Tokyo, Japan',
      },
      {
        'lat': 'not-a-number',
        'lon': '139.7',
        'display_name': 'Broken',
      },
    ]);

    expect(results, hasLength(1));
    expect(results.first.displayName, 'Senso-ji, Tokyo, Japan');
    expect(results.first.latitude, 35.7148);
    expect(results.first.longitude, 139.7967);
  });

  test('parseSearchResults returns empty for unexpected payloads', () {
    expect(GeocodingService.parseSearchResults(null), isEmpty);
    expect(GeocodingService.parseSearchResults({'lat': '1'}), isEmpty);
  });
}
