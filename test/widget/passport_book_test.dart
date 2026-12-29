import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/passport/domain/passport_stamp.dart';
import 'package:travl/features/passport/presentation/widgets/passport_book.dart';
import 'package:travl/features/passport/presentation/widgets/passport_stamp_tile.dart';

import '../helpers/pump_app.dart';

PassportStamp _stamp({
  required String code,
  required String country,
  int visits = 1,
  DateTime? date,
}) {
  return PassportStamp(
    countryCode: code,
    countryName: country,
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
            _stamp(code: 'PT', country: 'Portugal'),
            _stamp(code: 'ES', country: 'Spain'),
          ],
        ),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
    );

    expect(find.byKey(const ValueKey('passport-cover')), findsOneWidget);
    expect(find.byKey(const ValueKey('passport-country-count')), findsOneWidget);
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
            _stamp(code: 'PT', country: 'Portugal', visits: 2),
            _stamp(code: 'ES', country: 'Spain'),
            _stamp(code: 'IT', country: 'Italy'),
            _stamp(code: 'FR', country: 'France'),
            _stamp(code: 'JP', country: 'Japan'),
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
    expect(find.text('Tokyo'), findsNothing);
  });

  testWidgets('stamps show native and localized names and hide the city',
      (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          initialPage: 1,
          stamps: [
            _stamp(code: 'IT', country: 'Italy'),
            _stamp(code: 'IS', country: 'Iceland'),
            _stamp(code: 'JP', country: 'Japan'),
            _stamp(code: 'GR', country: 'Greece'),
          ],
        ),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('Italia'), findsOneWidget);
    expect(find.text('Italy'), findsOneWidget);
    expect(find.text('Ísland'), findsOneWidget);
    expect(find.text('Iceland'), findsOneWidget);
    expect(find.text('日本'), findsOneWidget);
    expect(find.text('Japan'), findsOneWidget);
    expect(find.text('Ελλάδα'), findsOneWidget);
    expect(find.text('Greece'), findsOneWidget);
    expect(find.text('Rome'), findsNothing);
    expect(find.text('Reykjavik'), findsNothing);
    expect(find.text('Tokyo'), findsNothing);
    expect(find.text('Athens'), findsNothing);
    expect(find.byKey(const ValueKey('passport-motto-IT')), findsNothing);
    expect(find.byKey(const ValueKey('passport-motto-JP')), findsNothing);
    expect(find.byKey(const ValueKey('passport-motto-IS')), findsNothing);
    expect(find.byKey(const ValueKey('passport-motto-GR')), findsOneWidget);
    expect(find.text('Ελευθερία ή θάνατος'), findsOneWidget);
  });

  testWidgets('hides the localized name when it matches the native name',
      (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          initialPage: 1,
          stamps: [
            _stamp(code: 'ES', country: 'Spain'),
            _stamp(code: 'AR', country: 'Argentina'),
          ],
        ),
      ),
      overrides: defaultOverrides(languageCode: 'es'),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('España'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('passport-localized-name-ES')),
      findsNothing,
    );
    expect(find.text('Argentina'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('passport-localized-name-AR')),
      findsNothing,
    );
    expect(find.text('Plus Ultra'), findsOneWidget);
    expect(find.text('En unión y libertad'), findsOneWidget);
  });

  testWidgets('unknown country codes fall back to the stored name',
      (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          initialPage: 1,
          stamps: [
            _stamp(code: 'ZZ', country: 'Unknown Land'),
          ],
        ),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('Unknown Land'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('passport-localized-name-ZZ')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('passport-motto-ZZ')), findsNothing);
  });

  testWidgets('desktop mouse drag moves the passport pager', (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PassportBook(
          stamps: [
            _stamp(code: 'IT', country: 'Italy'),
            _stamp(code: 'JP', country: 'Japan'),
          ],
        ),
      ),
      overrides: defaultOverrides(),
      themeMode: ThemeMode.dark,
    );

    expect(find.byKey(const ValueKey('passport-cover')), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('passport-page-view')),
      const Offset(-800, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('passport-stamp-page-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('passport-cover')), findsNothing);
  });
}
