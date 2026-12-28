import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/home/presentation/widgets/join_trip_dialog.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

Future<void> openJoinDialog(WidgetTester tester) async {
  await tester.tap(find.text('open-join'));
  await tester.pumpAndSettle();
}

Widget joinHost() {
  return Builder(
    builder: (context) => Scaffold(
      body: TextButton(
        onPressed: () {
          showDialog<void>(
            context: context,
            builder: (_) => const JoinTripDialog(userId: 'user-1'),
          );
        },
        child: const Text('open-join'),
      ),
    ),
  );
}

void main() {
  testWidgets('rejects an empty invite code', (tester) async {
    await pumpApp(
      tester,
      joinHost(),
      overrides: defaultOverrides(),
    );
    await openJoinDialog(tester);

    await tester.tap(find.widgetWithText(ElevatedButton, AppStrings.get('join_trip_join_trip', 'en')));
    await tester.pump();

    expect(
      find.text(AppStrings.get('enter_invite_code_error_join_trip', 'en')),
      findsOneWidget,
    );
  });

  testWidgets('auto-formats input and rejects an invalid code', (tester) async {
    await pumpApp(
      tester,
      joinHost(),
      overrides: defaultOverrides(),
    );
    await openJoinDialog(tester);

    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();

    expect(find.text('TRVL-ABC'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, AppStrings.get('join_trip_join_trip', 'en')));
    await tester.pump();

    expect(
      find.text(AppStrings.get('invalid_invite_code_join_trip', 'en')),
      findsOneWidget,
    );
  });

  testWidgets('joins a trip when the invite code is valid', (tester) async {
    final trips = FakeTripRepository();

    await pumpApp(
      tester,
      joinHost(),
      overrides: defaultOverrides(tripRepository: trips),
    );
    await openJoinDialog(tester);

    await tester.enterText(find.byType(TextField), '8k2m9q');
    await tester.pump();
    expect(find.text('TRVL-8K2M9Q'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, AppStrings.get('join_trip_join_trip', 'en')));
    await tester.pumpAndSettle();

    expect(trips.joinCalls, 1);
    expect(trips.lastJoinCode, 'TRVL-8K2M9Q');
    expect(find.text('trip:trip-1'), findsOneWidget);
  });

  testWidgets('accepts a pasted full invite code without duplicating TRVL-',
      (tester) async {
    final trips = FakeTripRepository();

    await pumpApp(
      tester,
      joinHost(),
      overrides: defaultOverrides(tripRepository: trips),
    );
    await openJoinDialog(tester);

    await tester.enterText(find.byType(TextField), '  trvl-8k2m9q  ');
    await tester.pump();
    expect(find.text('TRVL-8K2M9Q'), findsOneWidget);
    expect(find.text('TRVL-TRVL-8K2M9Q'), findsNothing);

    await tester.tap(find.widgetWithText(
        ElevatedButton, AppStrings.get('join_trip_join_trip', 'en')));
    await tester.pumpAndSettle();

    expect(trips.joinCalls, 1);
    expect(trips.lastJoinCode, 'TRVL-8K2M9Q');
  });
}
