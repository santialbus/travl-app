/// Builds Google Maps search URLs that work in the browser and as a native fallback.
class MapsUrls {
  MapsUrls._();

  static const String googleMapsSearchBase =
      'https://www.google.com/maps/search/?api=1&query=';

  /// Official Google Maps search URL.
  ///
  /// Prefers coordinates when both are present; otherwise uses [query].
  static String googleMapsSearch({
    String? query,
    double? latitude,
    double? longitude,
  }) {
    if (latitude != null && longitude != null) {
      return '$googleMapsSearchBase$latitude,$longitude';
    }

    final encoded = Uri.encodeComponent((query ?? '').trim());
    return '$googleMapsSearchBase$encoded';
  }

  /// Extracts a human-readable query from a stored maps URL, falling back to
  /// [locationName] or coordinates when the URL is missing or malformed.
  static String resolveQuery({
    String? mapsUrl,
    String? locationName,
    double? latitude,
    double? longitude,
  }) {
    if (latitude != null && longitude != null) {
      return '$latitude,$longitude';
    }

    final fromUrl = queryFromMapsUrl(mapsUrl);
    if (fromUrl.isNotEmpty) return fromUrl;

    final name = locationName?.trim() ?? '';
    if (name.isNotEmpty) return name;

    return '';
  }

  static String queryFromMapsUrl(String? mapsUrl) {
    if (mapsUrl == null || mapsUrl.trim().isEmpty) return '';

    try {
      final uri = Uri.parse(mapsUrl);
      final query = uri.queryParameters['query']?.trim() ?? '';
      if (query.isNotEmpty) return query;
    } catch (_) {
      // Fall through to the raw value when the stored URL cannot be parsed.
    }

    return '';
  }

  static bool hasMapTarget({
    String? mapsUrl,
    String? locationName,
    double? latitude,
    double? longitude,
  }) {
    if (latitude != null && longitude != null) return true;
    if (locationName != null && locationName.trim().isNotEmpty) return true;
    if (mapsUrl != null && mapsUrl.trim().isNotEmpty) return true;
    return false;
  }
}
