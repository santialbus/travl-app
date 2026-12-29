import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/passport/data/passport_country_catalog.dart';
import 'package:travl/features/passport/domain/passport_stamp_copy.dart';

void main() {
  test('catalog covers ISO countries with native and localized names', () {
    expect(passportCountryCatalog.length, greaterThan(190));
    for (final code in ['IT', 'JP', 'IS', 'AR', 'FR', 'ES', 'GR', 'PH']) {
      expect(passportCountryCatalog.containsKey(code), isTrue, reason: code);
    }
  });

  test('native and localized names follow the app language', () {
    final italyEn = resolvePassportStampCopy(
      countryCode: 'IT',
      fallbackName: 'ITALIA',
      languageCode: 'en',
    );
    expect(italyEn.nativeName, 'Italia');
    expect(italyEn.localizedName, 'Italy');

    final japanEs = resolvePassportStampCopy(
      countryCode: 'jp',
      fallbackName: 'Japan',
      languageCode: 'es',
    );
    expect(japanEs.nativeName, '日本');
    expect(japanEs.localizedName, 'Japón');

    final greeceDe = resolvePassportStampCopy(
      countryCode: 'GR',
      fallbackName: 'Greece',
      languageCode: 'de',
    );
    expect(greeceDe.nativeName, 'Ελλάδα');
    expect(greeceDe.localizedName, 'Griechenland');

    final icelandFr = resolvePassportStampCopy(
      countryCode: 'IS',
      fallbackName: 'Iceland',
      languageCode: 'fr',
    );
    expect(icelandFr.nativeName, 'Ísland');
    expect(icelandFr.localizedName, 'Islande');

    final spainJa = resolvePassportStampCopy(
      countryCode: 'ES',
      fallbackName: 'Spain',
      languageCode: 'ja',
    );
    expect(spainJa.nativeName, 'España');
    expect(spainJa.localizedName, 'スペイン');
  });

  test('hides the localized name when it matches the native name', () {
    final spainEs = resolvePassportStampCopy(
      countryCode: 'ES',
      fallbackName: 'Spain',
      languageCode: 'es',
    );
    expect(spainEs.nativeName, 'España');
    expect(spainEs.localizedName, isNull);

    final franceFr = resolvePassportStampCopy(
      countryCode: 'FR',
      fallbackName: 'France',
      languageCode: 'fr',
    );
    expect(franceFr.nativeName, 'France');
    expect(franceFr.localizedName, isNull);

    final argentinaEs = resolvePassportStampCopy(
      countryCode: 'AR',
      fallbackName: 'Argentina',
      languageCode: 'es',
    );
    expect(argentinaEs.nativeName, 'Argentina');
    expect(argentinaEs.localizedName, isNull);

    final japanJa = resolvePassportStampCopy(
      countryCode: 'JP',
      fallbackName: 'Japan',
      languageCode: 'ja',
    );
    expect(japanJa.nativeName, '日本');
    expect(japanJa.localizedName, isNull);
  });

  test('omits the motto when the country has none', () {
    expect(
      resolvePassportStampCopy(
        countryCode: 'IT',
        fallbackName: 'Italy',
        languageCode: 'en',
      ).motto,
      isNull,
    );
    expect(
      resolvePassportStampCopy(
        countryCode: 'JP',
        fallbackName: 'Japan',
        languageCode: 'en',
      ).motto,
      isNull,
    );
    expect(
      resolvePassportStampCopy(
        countryCode: 'IS',
        fallbackName: 'Iceland',
        languageCode: 'en',
      ).motto,
      isNull,
    );
  });

  test('includes official mottos in the original language', () {
    expect(
      resolvePassportStampCopy(
        countryCode: 'AR',
        fallbackName: 'Argentina',
        languageCode: 'en',
      ).motto,
      'En unión y libertad',
    );
    expect(
      resolvePassportStampCopy(
        countryCode: 'FR',
        fallbackName: 'France',
        languageCode: 'es',
      ).motto,
      'Liberté, égalité, fraternité',
    );
    expect(
      resolvePassportStampCopy(
        countryCode: 'ES',
        fallbackName: 'Spain',
        languageCode: 'en',
      ).motto,
      'Plus Ultra',
    );
  });

  test('falls back to the stored name for unknown codes', () {
    final copy = resolvePassportStampCopy(
      countryCode: 'XX',
      fallbackName: 'Atlantis',
      languageCode: 'en',
    );
    expect(copy.nativeName, 'Atlantis');
    expect(copy.localizedName, isNull);
    expect(copy.motto, isNull);
  });
}
