import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/passport/data/country_passport_table.dart';
import 'package:travl/features/passport/domain/passport_stamp_labels.dart';

void main() {
  test('looks up native and localized names for each app locale', () {
    const locales = {
      'en': 'Italy',
      'es': 'Italia',
      'de': 'Italien',
      'fr': 'Italie',
      'ja': 'イタリア',
    };

    for (final entry in locales.entries) {
      final labels = resolvePassportStampLabels(
        countryCode: 'IT',
        fallbackName: 'ITALIA',
        languageCode: entry.key,
      );
      expect(labels.nativeName, 'Italia');
      if (entry.value.toLowerCase() == 'italia') {
        expect(labels.localizedName, isNull);
      } else {
        expect(labels.localizedName, entry.value);
      }
    }

    final japanEn = resolvePassportStampLabels(
      countryCode: 'jp',
      fallbackName: 'Japan',
      languageCode: 'en',
    );
    expect(japanEn.nativeName, '日本');
    expect(japanEn.localizedName, 'Japan');

    final japanJa = resolvePassportStampLabels(
      countryCode: 'JP',
      fallbackName: 'Japan',
      languageCode: 'ja',
    );
    expect(japanJa.nativeName, '日本');
    expect(japanJa.localizedName, isNull);

    final greeceEs = resolvePassportStampLabels(
      countryCode: 'GR',
      fallbackName: 'Greece',
      languageCode: 'es',
    );
    expect(greeceEs.nativeName, 'Ελλάδα');
    expect(greeceEs.localizedName, 'Grecia');
  });

  test('hides the localized name when it matches the native name', () {
    final spainEs = resolvePassportStampLabels(
      countryCode: 'ES',
      fallbackName: 'Spain',
      languageCode: 'es',
    );
    expect(spainEs.nativeName, 'España');
    expect(spainEs.localizedName, isNull);

    final argentinaEn = resolvePassportStampLabels(
      countryCode: 'AR',
      fallbackName: 'Argentina',
      languageCode: 'en',
    );
    expect(argentinaEn.nativeName, 'Argentina');
    expect(argentinaEn.localizedName, isNull);

    final franceFr = resolvePassportStampLabels(
      countryCode: 'FR',
      fallbackName: 'France',
      languageCode: 'fr',
    );
    expect(franceFr.nativeName, 'France');
    expect(franceFr.localizedName, isNull);
  });

  test('omits the motto when the country has none', () {
    for (final code in ['IT', 'JP', 'IS']) {
      final labels = resolvePassportStampLabels(
        countryCode: code,
        fallbackName: code,
        languageCode: 'en',
      );
      expect(labels.motto, isNull, reason: '$code should have no motto');
    }

    expect(
      resolvePassportStampLabels(
        countryCode: 'AR',
        fallbackName: 'Argentina',
        languageCode: 'en',
      ).motto,
      'En unión y libertad',
    );
    expect(
      resolvePassportStampLabels(
        countryCode: 'FR',
        fallbackName: 'France',
        languageCode: 'en',
      ).motto,
      'Liberté, égalité, fraternité',
    );
    expect(
      resolvePassportStampLabels(
        countryCode: 'ES',
        fallbackName: 'Spain',
        languageCode: 'en',
      ).motto,
      'Plus Ultra',
    );
  });

  test('falls back to the stored name for unknown codes', () {
    final labels = resolvePassportStampLabels(
      countryCode: 'ZZ',
      fallbackName: 'Unknown Land',
      languageCode: 'es',
    );
    expect(labels.nativeName, 'Unknown Land');
    expect(labels.localizedName, isNull);
    expect(labels.motto, isNull);
    expect(countryPassportTable.containsKey('ZZ'), isFalse);
  });

  test('covers every app language for a large set of ISO codes', () {
    expect(countryPassportTable.length, greaterThan(200));
    for (final record in countryPassportTable.values) {
      expect(record.nativeName, isNotEmpty);
      for (final locale in ['en', 'es', 'de', 'fr', 'ja']) {
        expect(record.localizedName(locale), isNotEmpty);
      }
    }
  });
}
