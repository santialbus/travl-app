import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/auth/presentation/widgets/auth_button.dart';
import 'package:travl/features/shared/widgets/error_widget.dart';
import 'package:travl/features/shared/widgets/loading_indicator.dart';
import 'package:travl/features/trip/presentation/pages/expenses_page.dart';
import 'package:travl/features/trip/presentation/providers/expenses_provider.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('loading indicator shows a progress spinner', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoadingIndicator()),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('error widget shows the provided message', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AppErrorWidget(message: 'Boom')),
    );

    expect(find.text('Boom'), findsOneWidget);
  });

  testWidgets('auth button renders its label and handles taps', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AuthButton(
            onPressed: () => tapped = true,
            label: 'Continue',
          ),
        ),
      ),
    );

    await tester.tap(find.text('Continue'));
    expect(tapped, isTrue);
  });

  testWidgets('expenses page shows the empty state without Firebase',
      (tester) async {
    await pumpApp(
      tester,
      const ExpensesPage(tripId: 'trip-1'),
      overrides: [
        ...defaultOverrides(),
        tripExpensesProvider.overrideWith(
          (ref, tripId) => Stream.value(const []),
        ),
      ],
    );
    await tester.pump();

    expect(find.text(AppStrings.get('no_expenses_yet', 'en')), findsOneWidget);
    expect(find.text(AppStrings.get('add_expense', 'en')), findsOneWidget);
  });

  testWidgets('read-only expenses page hides the add action', (tester) async {
    await pumpApp(
      tester,
      const ExpensesPage(tripId: 'trip-1', isReadOnly: true),
      overrides: [
        ...defaultOverrides(),
        tripExpensesProvider.overrideWith(
          (ref, tripId) => Stream.value(const []),
        ),
      ],
    );
    await tester.pump();

    expect(find.text(AppStrings.get('no_expenses_yet', 'en')), findsOneWidget);
    expect(find.text(AppStrings.get('add_expense', 'en')), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
  });
}
