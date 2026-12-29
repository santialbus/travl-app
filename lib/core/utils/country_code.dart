/// Normalizes an ISO 3166-1 alpha-2 country code.
///
/// Returns the uppercase code, or `null` when [raw] is missing or invalid.
String? normalizeCountryCode(String? raw) {
  if (raw == null) return null;
  final code = raw.trim().toUpperCase();
  if (code.length != 2) return null;
  final first = code.codeUnitAt(0);
  final second = code.codeUnitAt(1);
  const a = 65;
  const z = 90;
  if (first < a || first > z || second < a || second > z) return null;
  return code;
}

bool isResolvedCountryCode(String? raw) => normalizeCountryCode(raw) != null;
