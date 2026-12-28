import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/auth/domain/entities/user_avatar.dart';
import 'package:travl/features/home/presentation/widgets/profile/dicebear_avatar.dart';
import 'package:travl/features/trip/presentation/providers/user_avatar_provider.dart';
import 'package:travl/features/trip/presentation/widgets/expenses/add_expense_bottom_sheet.dart';
import 'package:travl/features/trip/presentation/widgets/member_avatar.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('expense split list shows a saved avatar instead of an initial',
      (tester) async {
    await pumpApp(
      tester,
      const Scaffold(
        body: AddExpenseBottomSheet(
          tripId: 'trip-1',
          userId: 'user-2',
          members: ['user-2'],
        ),
      ),
      overrides: [
        ...defaultOverrides(),
        userAvatarProvider.overrideWith(
          (ref, userId) => Stream.value(
            userId == 'user-2'
                ? const UserAvatar(seed: 'quinn-avatar')
                : null,
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.byType(DiceBearAvatar), findsOneWidget);
    expect(find.text('Q'), findsNothing);
  });

  testWidgets('member avatar updates when the saved avatar stream changes',
      (tester) async {
    final controller = StreamController<UserAvatar?>.broadcast();
    addTearDown(controller.close);

    await pumpApp(
      tester,
      const Scaffold(
        body: MemberAvatar(userId: 'user-2', name: 'Quinn'),
      ),
      overrides: [
        ...defaultOverrides(),
        userAvatarProvider.overrideWith((ref, userId) {
          return controller.stream;
        }),
      ],
    );
    await tester.pump();

    expect(find.text('Q'), findsOneWidget);
    expect(find.byType(DiceBearAvatar), findsNothing);

    controller.add(const UserAvatar(seed: 'quinn-avatar'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(DiceBearAvatar), findsOneWidget);
    expect(find.text('Q'), findsNothing);

    controller.add(null);
    await tester.pump();
    await tester.pump();

    expect(find.byType(DiceBearAvatar), findsNothing);
    expect(find.text('Q'), findsOneWidget);
  });
}
