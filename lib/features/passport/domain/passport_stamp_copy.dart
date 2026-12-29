import '../../../core/utils/country_code.dart';
import '../data/passport_country_catalog.dart';

/// Resolved stamp labels derived from an ISO country code and app language.
class PassportStampCopy {
  final String nativeName;
  final String? localizedName;
  final String? motto;

  const PassportStampCopy({
    required this.nativeName,
    this.localizedName,
    this.motto,
  });
}

bool _sameCountryName(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();

/// Looks up native name, localized name and motto for a passport stamp.
///
/// Unknown codes fall back to [fallbackName] and omit the motto. The localized
/// name is hidden when it matches the native name.
PassportStampCopy resolvePassportStampCopy({
  required String countryCode,
  required String fallbackName,
  required String languageCode,
}) {
  final code = normalizeCountryCode(countryCode);
  final record = code == null ? null : passportCountryCatalog[code];
  if (record == null) {
    final stored = fallbackName.trim();
    return PassportStampCopy(
      nativeName: stored.isEmpty ? countryCode.toUpperCase() : stored,
    );
  }

  final localized = record.localizedName(languageCode).trim();
  final motto = record.motto?.trim();
  return PassportStampCopy(
    nativeName: record.nativeName,
    localizedName:
        localized.isEmpty || _sameCountryName(localized, record.nativeName)
            ? null
            : localized,
    motto: (motto == null || motto.isEmpty) ? null : motto,
  );
}
