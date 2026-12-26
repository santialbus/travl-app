import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';

void main() {
  const languages = AppStrings.supportedLanguageCodes;

  test('every key has a non-empty translation in all five languages', () {
    final missing = <String>[];
    final empty = <String>[];

    for (final entry in AppStrings.translations.entries) {
      for (final language in languages) {
        final value = entry.value[language];
        if (value == null) {
          missing.add('${entry.key}.$language');
        } else if (value.trim().isEmpty) {
          empty.add('${entry.key}.$language');
        }
      }
    }

    expect(missing, isEmpty, reason: 'Missing translations: $missing');
    expect(empty, isEmpty, reason: 'Empty translations: $empty');
  });

  test('placeholder tokens stay aligned across languages', () {
    final mismatches = <String>[];
    final placeholder = RegExp(r'\{(\w+)\}');

    for (final entry in AppStrings.translations.entries) {
      final english = placeholder
          .allMatches(entry.value['en'] ?? '')
          .map((m) => m.group(1))
          .toSet();

      for (final language in languages) {
        final tokens = placeholder
            .allMatches(entry.value[language] ?? '')
            .map((m) => m.group(1))
            .toSet();
        if (tokens.length != english.length || !tokens.containsAll(english)) {
          mismatches.add('${entry.key}.$language');
        }
      }
    }

    expect(mismatches, isEmpty, reason: 'Placeholder mismatches: $mismatches');
  });

  test('falls back to English and then to the raw key', () {
    expect(AppStrings.get('cancel', 'es'), 'Cancelar');
    expect(AppStrings.get('cancel', 'pt'), 'Cancel');
    expect(AppStrings.get('missing_key_xyz', 'en'), 'missing_key_xyz');
  });

  test('replaces {name} and other parameters', () {
    expect(
      AppStrings.get(
        'notification_member_body',
        'en',
        params: {'name': 'Ada'},
      ),
      'Ada has joined the trip.',
    );
    expect(
      AppStrings.get(
        'you_label',
        'es',
        params: {'name': 'Ada'},
      ),
      contains('Ada'),
    );
  });

  test('leaves unused placeholders untouched when params are omitted', () {
    expect(
      AppStrings.get('notification_member_body', 'en'),
      contains('{name}'),
    );
  });
}
