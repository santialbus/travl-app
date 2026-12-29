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
  required String city,
  int visits = 1,
  DateTime? date,
}) {
  return PassportStamp(
    countryCode: code,
    countryName: country,
    city: city,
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
            _stamp(code: 'PT', country: 'Portugal', city: 'Lisbon'),
            _stamp(code: 'ES', country: 'Spain', city: 'Madrid'),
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
            _stamp(
              code: 'PT',
              country: 'Portugal',
              city: 'Lisbon',
              visits: 2,
            ),
            _stamp(code: 'ES', country: 'Spain', city: 'Madrid'),
            _stamp(code: 'IT', country: 'Italy', city: 'Rome'),
            _stamp(code: 'FR', country: 'France', city: 'Paris'),
            _stamp(code: 'JP', country: 'Japan', city: 'Tokyo'),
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
    expect(find.text('Lisbon'), findsOneWidget);
    expect(find.text('Tokyo'), findsNothing);

    await tester.fling(
      find.byKey(const ValueKey('passport-page-view')),
      const Offset(-400, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('passport-stamp-page-2')), findsOneWidget);
    expect(find.byType(PassportStampTile), findsOneWidget);
    expect(find.text('Tokyo'), findsOneWidget);
  });
}
