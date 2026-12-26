/// Builds tracker URLs for a commercial flight number.
class FlightTrackerUrls {
  FlightTrackerUrls._();

  /// Strips spaces and hyphens, then lowercases the code.
  /// Example: `IB 6251` / `IB-6251` → `ib6251`.
  static String normalize(String flightNumber) {
    return flightNumber.replaceAll(RegExp(r'[\s\-]'), '').toLowerCase();
  }

  /// Official FlightRadar24 flight-number page.
  ///
  /// Using the bare path `/{code}` makes FlightRadar24 treat the value as an
  /// aircraft hex code and fail with HTTP 422.
  static String flightRadar24(String flightNumber) {
    return 'https://www.flightradar24.com/data/flights/${normalize(flightNumber)}';
  }

  static String flightAware(String flightNumber) {
    final code = flightNumber.replaceAll(RegExp(r'[\s\-]'), '').toUpperCase();
    return 'https://www.flightaware.com/live/flight/$code';
  }

  static String googleFlights(String flightNumber) {
    final code = flightNumber.replaceAll(RegExp(r'[\s\-]'), '').toUpperCase();
    return 'https://www.google.com/travel/flights?q=${Uri.encodeQueryComponent(code)}';
  }
}
