import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/home/presentation/widgets/profile_tab.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump_app.dart';

void main() {
  testWidgets('profile shows the nickname and opens the editor', (tester) async {
    final auth = FakeAuthRepository(currentUser: testUser(nickname: 'ada'));

    await pumpApp(
      tester,
      const ProfileTab(),
      overrides: defaultOverrides(authRepository: auth),
    );
    await tester.pumpAndSettle();

    expect(find.text('@ada'), findsWidgets);

    await tester.tap(find.text(AppStrings.get('nickname', 'en')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.get('edit_nickname', 'en')), findsOneWidget);
    expect(find.byKey(const Key('nickname-field')), findsOneWidget);
  });

  testWidgets('preferences editor validates and saves a new nickname',
      (tester) async {
    final auth = FakeAuthRepository(
      currentUser: testUser(nickname: 'ada'),
      takenNicknames: {'taken.nick'},
    );

    await pumpApp(
      tester,
      const ProfileTab(),
      overrides: defaultOverrides(authRepository: auth),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.get('nickname', 'en')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('nickname-field')), 'taken.nick');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text(AppStrings.get('nickname_taken', 'en')), findsWidgets);

    await tester.enterText(find.byKey(const Key('nickname-field')), 'ada.l');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    await tester.tap(find.text(AppStrings.get('save', 'en')));
    await tester.pumpAndSettle();

    expect(auth.nicknameUpdateCalls, 1);
    expect(auth.lastUpdatedNickname, 'ada.l');
  });
}
