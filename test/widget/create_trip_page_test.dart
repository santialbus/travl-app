import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/trip/presentation/pages/create_trip_page.dart';

import 'package:travl/core/services/geocoding_service.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

const _lisbon = GeocodingResult(
  latitude: 38.7223,
  longitude: -9.1393,
  displayName: 'Lisbon, Lisbon District, Portugal',
);

void main() {
  testWidgets('shows validation errors for empty name and destination',
      (tester) async {
    await pumpApp(
      tester,
      const CreateTripPage(),
      overrides: defaultOverrides(),
    );

    await tester.tap(find.widgetWithText(
        ElevatedButton, AppStrings.get('create_trip', 'en')));
    await tester.pump();

    expect(find.text('Trip name is required'), findsOneWidget);
    expect(find.text('Destination is required'), findsOneWidget);
  });

  testWidgets('rejects a trip name longer than 50 characters', (tester) async {
    await pumpApp(
      tester,
      const CreateTripPage(),
      overrides: defaultOverrides(),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'a' * 51);
    await tester.enterText(find.byType(TextFormField).at(1), 'Lisbon');
    await tester.tap(find.widgetWithText(
        ElevatedButton, AppStrings.get('create_trip', 'en')));
    await tester.pump();

    expect(
        find.text('Trip name must be less than 50 characters'), findsOneWidget);
  });

  testWidgets('asks for dates after picking a city from the list',
      (tester) async {
    await pumpApp(
      tester,
      const CreateTripPage(),
      overrides: defaultOverrides(
        placeSearchService: FakePlaceSearchService(results: const [_lisbon]),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Summer');
    await tester.enterText(find.byType(TextFormField).at(1), 'Lisb');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
    await tester.tap(find.text(_lisbon.displayName));
    await tester.pump();

    expect(find.text('Lisbon, Portugal'), findsOneWidget);

    await tester.tap(find.widgetWithText(
        ElevatedButton, AppStrings.get('create_trip', 'en')));
    await tester.pump();

    expect(
      find.text(AppStrings.get('select_start_end_dates', 'en')),
      findsOneWidget,
    );
  });

  testWidgets('rejects a destination not picked from the list', (tester) async {
    await pumpApp(
      tester,
      const CreateTripPage(),
      overrides: defaultOverrides(),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Summer');
    await tester.enterText(
        find.byType(TextFormField).at(1), 'Tokyo-to Sheisse');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tap(find.widgetWithText(
        ElevatedButton, AppStrings.get('create_trip', 'en')));
    await tester.pump();

    expect(
      find.text(AppStrings.get('destination_pick_suggestion', 'en')),
      findsOneWidget,
    );
  });
}
