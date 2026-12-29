import '../../../core/utils/country_code.dart';
import '../data/country_passport_table.dart';

/// Display strings for a passport stamp, derived from the ISO country code.
class PassportStampLabels {
  final String nativeName;
  final String? localizedName;
  final String? motto;

  const PassportStampLabels({
    required this.nativeName,
    this.localizedName,
    this.motto,
  });
}

/// Looks up native name, app-language name, and optional motto.
///
/// Unknown codes fall back to [fallbackName] (the stored destination country).
/// The localized name is omitted when it matches the native name.
PassportStampLabels resolvePassportStampLabels({
  required String countryCode,
  required String fallbackName,
  required String languageCode,
}) {
  final code = normalizeCountryCode(countryCode);
  final record = code == null ? null : countryPassportTable[code];
  if (record == null) {
    final fallback = fallbackName.trim();
    return PassportStampLabels(
      nativeName: fallback.isEmpty ? countryCode : fallback,
    );
  }

  final nativeName = record.nativeName;
  final localized = record.localizedName(languageCode).trim();
  final showLocalized =
      localized.isNotEmpty && !_sameCountryName(nativeName, localized);

  return PassportStampLabels(
    nativeName: nativeName,
    localizedName: showLocalized ? localized : null,
    motto: record.motto,
  );
}

bool _sameCountryName(String a, String b) {
  return a.trim().toLowerCase() == b.trim().toLowerCase();
}
