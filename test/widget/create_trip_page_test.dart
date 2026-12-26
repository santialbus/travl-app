import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/trip/presentation/pages/create_trip_page.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('shows validation errors for empty name and destination',
      (tester) async {
    await pumpApp(
      tester,
      const CreateTripPage(),
      overrides: defaultOverrides(),
    );

    await tester.tap(find.widgetWithText(ElevatedButton, AppStrings.get('create_trip', 'en')));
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
    await tester.tap(find.widgetWithText(ElevatedButton, AppStrings.get('create_trip', 'en')));
    await tester.pump();

    expect(find.text('Trip name must be less than 50 characters'), findsOneWidget);
  });

  testWidgets('asks for dates after the form fields are valid', (tester) async {
    await pumpApp(
      tester,
      const CreateTripPage(),
      overrides: defaultOverrides(),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Lisbon');
    await tester.enterText(find.byType(TextFormField).at(1), 'Portugal');
    await tester.tap(find.widgetWithText(ElevatedButton, AppStrings.get('create_trip', 'en')));
    await tester.pump();

    expect(
      find.text(AppStrings.get('select_start_end_dates', 'en')),
      findsOneWidget,
    );
  });
}
