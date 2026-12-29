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

  test('uses singular and plural day labels in every language', () {
    expect(AppStrings.counted(1, 'trip_day', 'trip_days', 'en'), '1 day');
    expect(AppStrings.counted(3, 'trip_day', 'trip_days', 'en'), '3 days');
    expect(AppStrings.counted(1, 'trip_day', 'trip_days', 'es'), '1 día');
    expect(AppStrings.counted(3, 'trip_day', 'trip_days', 'es'), '3 días');
    expect(AppStrings.counted(1, 'trip_day', 'trip_days', 'de'), '1 Tag');
    expect(AppStrings.counted(3, 'trip_day', 'trip_days', 'de'), '3 Tage');
    expect(AppStrings.counted(1, 'trip_day', 'trip_days', 'fr'), '1 jour');
    expect(AppStrings.counted(3, 'trip_day', 'trip_days', 'fr'), '3 jours');
    expect(AppStrings.counted(1, 'trip_day', 'trip_days', 'ja'), '1 日');
    expect(AppStrings.counted(3, 'trip_day', 'trip_days', 'ja'), '3 日');
  });

  test('uses singular and plural member labels in every language', () {
    expect(AppStrings.counted(1, 'trip_member', 'trip_members', 'en'), '1 member');
    expect(
      AppStrings.counted(2, 'trip_member', 'trip_members', 'en'),
      '2 members',
    );
    expect(
      AppStrings.counted(1, 'trip_member', 'trip_members', 'es'),
      '1 miembro',
    );
    expect(
      AppStrings.counted(2, 'trip_member', 'trip_members', 'es'),
      '2 miembros',
    );
    expect(
      AppStrings.counted(1, 'trip_member', 'trip_members', 'de'),
      '1 Mitglied',
    );
    expect(
      AppStrings.counted(2, 'trip_member', 'trip_members', 'de'),
      '2 Mitglieder',
    );
    expect(AppStrings.counted(1, 'trip_member', 'trip_members', 'fr'), '1 membre');
    expect(
      AppStrings.counted(2, 'trip_member', 'trip_members', 'fr'),
      '2 membres',
    );
    expect(
      AppStrings.counted(1, 'trip_member', 'trip_members', 'ja'),
      '1 メンバー',
    );
    expect(
      AppStrings.counted(2, 'trip_member', 'trip_members', 'ja'),
      '2 メンバー',
    );
  });

  test('uses person/people wording for expense participant counts', () {
    expect(
      AppStrings.get('paid_by_one_person', 'en', params: {'name': 'Ada'}),
      'Paid by Ada · 1 person',
    );
    expect(
      AppStrings.get(
        'paid_by_with_count',
        'en',
        params: {'name': 'Ada', 'count': '2'},
      ),
      'Paid by Ada · 2 people',
    );
    expect(
      AppStrings.get('paid_by_one_person', 'es', params: {'name': 'Ada'}),
      'Pagado por Ada · 1 persona',
    );
    expect(
      AppStrings.get(
        'paid_by_with_count',
        'es',
        params: {'name': 'Ada', 'count': '2'},
      ),
      'Pagado por Ada · 2 personas',
    );
    expect(
      AppStrings.get('paid_by_one_person', 'de', params: {'name': 'Ada'}),
      'Bezahlt von Ada · 1 Person',
    );
    expect(
      AppStrings.get('paid_by_one_person', 'fr', params: {'name': 'Ada'}),
      'Payé par Ada · 1 personne',
    );
    expect(
      AppStrings.get('paid_by_one_person', 'ja', params: {'name': 'Ada'}),
      'Adaが支払いました · 1人',
    );
  });

  test('translates the DAY label used in timeline headers', () {
    expect(AppStrings.get('day_label', 'en'), 'Day');
    expect(AppStrings.get('day_label', 'es'), 'Día');
    expect(AppStrings.get('day_label', 'de'), 'Tag');
    expect(AppStrings.get('day_label', 'fr'), 'Jour');
    expect(AppStrings.get('day_label', 'ja'), '日');

    expect(
      '${AppStrings.get('day_label', 'es')} 1'.toUpperCase(),
      'DÍA 1',
    );
    expect(
      AppStrings.get(
        'day_header',
        'es',
        params: {'title': 'DÍA 1', 'date': 'DIC 26'},
      ),
      'DÍA 1 · DIC 26',
    );
  });

  test('translates bottom navigation labels', () {
    expect(AppStrings.get('trips_tab', 'es'), 'Viajes');
    expect(AppStrings.get('map_tab', 'es'), 'Mapa');
    expect(AppStrings.get('passport_tab', 'es'), 'Pasaporte');
    expect(AppStrings.get('profile_tab', 'es'), 'Perfil');
  });

  test('replaces the leftover qr code semantics label', () {
    expect(AppStrings.get('invite_qr_label', 'en'), 'Invite QR code');
    expect(AppStrings.get('invite_qr_label', 'es'), 'Código QR de invitación');
  });
}

