import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/trip/presentation/widgets/expenses/add_expense_bottom_sheet.dart';
import 'package:travl/features/trip/presentation/widgets/member_name_label.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('member labels show the nickname under the display name',
      (tester) async {
    await pumpApp(
      tester,
      const Scaffold(
        body: MemberNameLabel(userId: 'user-2'),
      ),
      overrides: defaultOverrides(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quinn'), findsOneWidget);
    expect(find.text('@quinn'), findsOneWidget);
  });

  testWidgets('expense participants show nicknames', (tester) async {
    await pumpApp(
      tester,
      const Scaffold(
        body: AddExpenseBottomSheet(
          tripId: 'trip-1',
          userId: 'user-1',
          members: ['user-1', 'user-2'],
        ),
      ),
      overrides: defaultOverrides(),
    );
    await tester.pumpAndSettle();

    expect(find.text('@ada'), findsOneWidget);
    expect(find.text('@quinn'), findsOneWidget);
  });
}
