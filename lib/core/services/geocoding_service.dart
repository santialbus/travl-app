import 'dart:convert';
import 'package:http/http.dart' as http;

import '../utils/country_code.dart';

class GeocodingResult {
  final double latitude;
  final double longitude;
  final String displayName;
  final String? countryCode;
  final String? city;
  final String? countryName;

  const GeocodingResult({
    required this.latitude,
    required this.longitude,
    required this.displayName,
    this.countryCode,
    this.city,
    this.countryName,
  });
}

class GeocodingService {
  GeocodingService._();

  static const String _baseUrl = 'https://nominatim.openstreetmap.org';
  static const String userAgent = 'Travl App (travl@app.com)';

  /// Geocodifica una ciudad o destino
  static Future<GeocodingResult?> geocode(String query) async {
    final results = await searchPlaces(query, limit: 1);
    if (results.isEmpty) return null;
    return results.first;
  }

  /// Busca varios lugares coincidentes en Nominatim.
  static Future<List<GeocodingResult>> searchPlaces(
    String query, {
    int limit = 5,
    http.Client? client,
    bool citiesOnly = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final httpClient = client ?? http.Client();
    final ownsClient = client == null;

    try {
      final uri = Uri.parse(
        '$_baseUrl/search?q=${Uri.encodeComponent(trimmed)}&format=json&limit=$limit'
        '&addressdetails=1'
        '${citiesOnly ? '&featureType=settlement' : ''}',
      );

      final response = await httpClient.get(
        uri,
        headers: {
          'User-Agent': userAgent,
        },
      );

      if (response.statusCode != 200) return const [];

      return parseSearchResults(jsonDecode(response.body));
    } catch (_) {
      return const [];
    } finally {
      if (ownsClient) {
        httpClient.close();
      }
    }
  }

  /// Parses a Nominatim `/search` JSON payload into typed results.
  static List<GeocodingResult> parseSearchResults(dynamic data) {
    if (data is! List) return const [];

    final results = <GeocodingResult>[];
    for (final item in data) {
      if (item is! Map) continue;
      final lat = double.tryParse('${item['lat']}');
      final lon = double.tryParse('${item['lon']}');
      final displayName = item['display_name']?.toString().trim() ?? '';
      if (lat == null || lon == null || displayName.isEmpty) continue;

      final address = item['address'];
      String? countryCode;
      String? city;
      String? countryName;
      if (address is Map) {
        countryCode = normalizeCountryCode(address['country_code']?.toString());
        countryName = _nonEmpty(address['country']);
        city = _nonEmpty(address['city']) ??
            _nonEmpty(address['town']) ??
            _nonEmpty(address['village']) ??
            _nonEmpty(address['municipality']) ??
            _nonEmpty(address['county']) ??
            _nonEmpty(item['name']);
      }

      results.add(
        GeocodingResult(
          latitude: lat,
          longitude: lon,
          displayName: displayName,
          countryCode: countryCode,
          city: city,
          countryName: countryName,
        ),
      );
    }
    return results;
  }

  /// Geocodifica múltiples ciudades
  static Future<Map<String, GeocodingResult>> geocodeMultiple(
    List<String> queries,
  ) async {
    final results = <String, GeocodingResult>{};

    for (final query in queries) {
      final result = await geocode(query);
      if (result != null) {
        results[query] = result;
      }
      // Nominatim tiene rate limit — esperar 1 segundo entre requests
      await Future.delayed(const Duration(milliseconds: 1000));
    }

    return results;
  }

  static String? _nonEmpty(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
