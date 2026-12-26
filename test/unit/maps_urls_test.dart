import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/utils/maps_urls.dart';

void main() {
  group('MapsUrls', () {
    test('builds a Google Maps search URL from a text location', () {
      expect(
        MapsUrls.googleMapsSearch(query: 'Senso-ji'),
        'https://www.google.com/maps/search/?api=1&query=Senso-ji',
      );
    });

    test('encodes spaces and special characters in the query', () {
      expect(
        MapsUrls.googleMapsSearch(query: 'Senso-ji Temple'),
        'https://www.google.com/maps/search/?api=1&query=Senso-ji%20Temple',
      );
    });

    test('prefers coordinates when both latitude and longitude exist', () {
      expect(
        MapsUrls.googleMapsSearch(
          query: 'Senso-ji',
          latitude: 35.7148,
          longitude: 139.7967,
        ),
        'https://www.google.com/maps/search/?api=1&query=35.7148,139.7967',
      );
    });

    test('resolves a query from a stored maps URL or location name', () {
      expect(
        MapsUrls.resolveQuery(
          mapsUrl:
              'https://www.google.com/maps/search/?api=1&query=Senso-ji',
        ),
        'Senso-ji',
      );
      expect(
        MapsUrls.resolveQuery(locationName: 'Senso-ji'),
        'Senso-ji',
      );
      expect(
        MapsUrls.hasMapTarget(locationName: 'Senso-ji'),
        isTrue,
      );
      expect(MapsUrls.hasMapTarget(), isFalse);
    });

    test('keeps coordinates when regenerating a maps URL after an edit', () {
      final mapsUrl = MapsUrls.googleMapsSearch(
        query: 'Senso-ji Temple',
        latitude: 35.7148,
        longitude: 139.7967,
      );

      expect(mapsUrl, contains('35.7148,139.7967'));
      expect(
        MapsUrls.resolveQuery(
          mapsUrl: mapsUrl,
          locationName: 'Senso-ji Temple',
          latitude: 35.7148,
          longitude: 139.7967,
        ),
        '35.7148,139.7967',
      );
    });
  });
}
