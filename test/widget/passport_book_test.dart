import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/core/utils/country_flags.dart';
import 'package:travl/features/passport/domain/passport_stamp.dart';
import 'package:travl/features/passport/presentation/widgets/passport_book.dart';
import 'package:travl/features/passport/presentation/widgets/passport_stamp_tile.dart';

import '../helpers/pump_app.dart';

PassportStamp _stamp({
  required String code,
  required String fallbackName,
  int visits = 1,
  DateTime? date,
}) {
  return PassportStamp(
    countryCode: code,
    fallbackName: fallbackName,
    firstVisitDate: date ?? DateTime(2026, 3, 2),
    visitCount: visits,
  );
}

void main() {
  testWidgets('cover shows the visited country counter', (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          stamps: [
            _stamp(code: 'PT', fallbackName: 'Portugal'),
            _stamp(code: 'ES', fallbackName: 'Spain'),
          ],
        ),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
    );

    expect(find.byKey(const ValueKey('passport-cover')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('passport-country-count')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(
      find.text(AppStrings.get('passport_countries_visited', 'en')),
      findsOneWidget,
    );
  });

  testWidgets('empty cover shows the empty state', (tester) async {
    await pumpApp(
      tester,
      const Scaffold(
        body: PassportBook(stamps: []),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
    );

    expect(find.byKey(const ValueKey('passport-empty-state')), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(
      find.text(AppStrings.get('passport_empty_description', 'en')),
      findsOneWidget,
    );
  });

  testWidgets('stamp pages show four stamps and an x2 badge', (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          stamps: [
            _stamp(
              code: 'PT',
              fallbackName: 'Portugal',
              visits: 2,
            ),
            _stamp(code: 'ES', fallbackName: 'Spain'),
            _stamp(code: 'IT', fallbackName: 'Italy'),
            _stamp(code: 'FR', fallbackName: 'France'),
            _stamp(code: 'JP', fallbackName: 'Japan'),
          ],
        ),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
    );

    await tester.fling(
      find.byKey(const ValueKey('passport-page-view')),
      const Offset(-400, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('passport-stamp-page-1')), findsOneWidget);
    expect(find.byType(PassportStampTile), findsNWidgets(4));
    expect(find.text('x2'), findsOneWidget);
    expect(find.text('Lisbon'), findsNothing);
    expect(find.text('Madrid'), findsNothing);
    expect(find.text('Italia'), findsOneWidget);
    expect(find.text('Italy'), findsOneWidget);
    expect(find.text('España'), findsOneWidget);
    expect(find.text('Spain'), findsOneWidget);
    expect(find.text('Plus Ultra'), findsOneWidget);
    expect(find.text('Liberté, égalité, fraternité'), findsOneWidget);
    expect(find.byKey(const ValueKey('passport-stamp-motto-IT')), findsNothing);
    expect(find.text('日本'), findsNothing);

    await tester.fling(
      find.byKey(const ValueKey('passport-page-view')),
      const Offset(-400, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('passport-stamp-page-2')), findsOneWidget);
    expect(find.byType(PassportStampTile), findsOneWidget);
    expect(find.text('日本'), findsOneWidget);
    expect(find.text('Japan'), findsOneWidget);
    expect(find.byKey(const ValueKey('passport-stamp-motto-JP')), findsNothing);
  });

  testWidgets('hides the localized name when it matches the native name',
      (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          initialPage: 1,
          stamps: [
            _stamp(code: 'FR', fallbackName: 'France'),
          ],
        ),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('France'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('passport-stamp-localized-FR')),
      findsNothing,
    );
  });

  testWidgets('shows Spanish localized names when the app language is Spanish',
      (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          initialPage: 1,
          stamps: [
            _stamp(code: 'IT', fallbackName: 'Italy'),
            _stamp(code: 'JP', fallbackName: 'Japan'),
            _stamp(code: 'ES', fallbackName: 'Spain'),
          ],
        ),
      ),
      overrides: defaultOverrides(languageCode: 'es'),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('Italia'), findsOneWidget);
    expect(find.text('日本'), findsOneWidget);
    expect(find.text('Japón'), findsOneWidget);
    expect(find.text('España'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('passport-stamp-localized-IT')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('passport-stamp-localized-ES')),
      findsNothing,
    );
    expect(find.text('Italy'), findsNothing);
    expect(find.text('Spain'), findsNothing);
  });

  testWidgets('unknown country codes fall back to the stored name',
      (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          initialPage: 1,
          stamps: [
            _stamp(code: 'XX', fallbackName: 'Atlantis'),
          ],
        ),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('Atlantis'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('passport-stamp-localized-XX')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('passport-stamp-motto-XX')), findsNothing);
  });

  testWidgets('desktop mouse drag opens the passport pager', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
    });

    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          stamps: [
            _stamp(code: 'IT', fallbackName: 'Italy'),
            _stamp(code: 'JP', fallbackName: 'Japan'),
          ],
        ),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
      size: const Size(390, 844),
    );

    expect(find.byKey(const ValueKey('passport-cover')), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('passport-page-view')),
      const Offset(-280, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('passport-stamp-page-1')), findsOneWidget);
    expect(find.byType(PassportStampTile), findsNWidgets(2));
  });

  testWidgets('each stamp is visibly rotated with a deterministic angle',
      (tester) async {
    final stamps = [
      _stamp(code: 'IT', fallbackName: 'Italy'),
      _stamp(code: 'JP', fallbackName: 'Japan'),
      _stamp(code: 'FR', fallbackName: 'France'),
      _stamp(code: 'ES', fallbackName: 'Spain'),
    ];

    Future<Map<String, double>> pumpAndReadAngles() async {
      await pumpApp(
        tester,
        Scaffold(
          body: PassportBook(
            initialPage: 1,
            stamps: stamps,
          ),
        ),
        overrides: defaultOverrides(),
        themeMode: ThemeMode.dark,
      );

      final angles = <String, double>{};
      for (final stamp in stamps) {
        final transform = tester.widget<Transform>(
          find.byKey(ValueKey('passport-stamp-rotation-${stamp.countryCode}')),
        );
        final matrix = transform.transform;
        angles[stamp.countryCode] = math.atan2(
          matrix.entry(1, 0),
          matrix.entry(0, 0),
        );
      }
      return angles;
    }

    final first = await pumpAndReadAngles();
    for (final stamp in stamps) {
      expect(
        first[stamp.countryCode],
        closeTo(stampRotationRadians(stamp.countryCode), 0.0001),
      );
      expect(
        first[stamp.countryCode]!.abs(),
        greaterThanOrEqualTo(6 * math.pi / 180),
      );
    }

    final second = await pumpAndReadAngles();
    expect(second, first);
  });

  testWidgets('stamp dates use the English medium format', (tester) async {
    final visit = DateTime(2024, 4, 12);
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          initialPage: 1,
          stamps: [
            _stamp(code: 'IT', fallbackName: 'Italy', date: visit),
          ],
        ),
      ),
      overrides: defaultOverrides(languageCode: 'en'),
      themeMode: ThemeMode.dark,
    );

    expect(find.text(DateFormat.yMMMd('en').format(visit)), findsOneWidget);
    expect(find.text('Apr 12, 2024'), findsOneWidget);
  });

  testWidgets('stamp dates use the Spanish medium format', (tester) async {
    final visit = DateTime(2024, 4, 12);
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          initialPage: 1,
          stamps: [
            _stamp(code: 'IT', fallbackName: 'Italy', date: visit),
          ],
        ),
      ),
      overrides: defaultOverrides(languageCode: 'es'),
      themeMode: ThemeMode.dark,
    );

    expect(find.text(DateFormat.yMMMd('es').format(visit)), findsOneWidget);
    expect(find.text('12 abr 2024'), findsOneWidget);
    expect(find.text('abr 12, 2024'), findsNothing);
  });
}
