import 'country_code.dart';

/// Builds a regional-indicator flag emoji from an ISO 3166-1 alpha-2 code.
String? flagEmojiForCountryCode(String? raw) {
  final code = normalizeCountryCode(raw);
  if (code == null) return null;
  const regionalIndicatorA = 0x1F1E6;
  return String.fromCharCodes(
    code.codeUnits.map((unit) => regionalIndicatorA + unit - 0x41),
  );
}

/// Deterministic stamp rotation in radians, stable across rebuilds.
///
/// The angle is never zero, so every stamp sits slightly askew.
double stampRotationRadians(String countryCode) {
  final code = normalizeCountryCode(countryCode) ?? countryCode;
  var hash = 0;
  for (final unit in code.codeUnits) {
    hash = 0x1fffffff & (hash * 31 + unit);
  }
  var degrees = (hash % 17) - 8; // -8° .. +8°
  if (degrees == 0) {
    degrees = (hash & 1) == 0 ? 4 : -4;
  }
  return degrees * 3.141592653589793 / 180;
}

int stampInkIndex(String countryCode) {
  final code = normalizeCountryCode(countryCode) ?? countryCode;
  var hash = 0;
  for (final unit in code.codeUnits) {
    hash = 0x1fffffff & (hash * 33 + unit);
  }
  return hash.abs() % 4;
}
