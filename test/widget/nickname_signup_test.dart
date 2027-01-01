import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/auth/presentation/pages/auth_page.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  testWidgets('sign up shows a nickname field with live format validation',
      (tester) async {
    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: FakeAuthRepository()),
    );

    await tester.tap(find.text(AppStrings.get('no_account_sign_up', 'en')));
    await tester.pump();

    expect(find.byKey(const Key('nickname-field')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('nickname-field')), 'ab');
    await tester.pump();

    expect(
      find.text(AppStrings.get('nickname_too_short', 'en')),
      findsOneWidget,
    );
  });

  testWidgets('sign up live-checks nickname availability', (tester) async {
    final auth = FakeAuthRepository(takenNicknames: {'taken.nick'});

    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: auth),
    );

    await tester.tap(find.text(AppStrings.get('no_account_sign_up', 'en')));
    await tester.pump();

    await tester.enterText(find.byKey(const Key('nickname-field')), 'taken.nick');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text(AppStrings.get('nickname_taken', 'en')), findsWidgets);

    await tester.enterText(find.byKey(const Key('nickname-field')), 'free.nick');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text(AppStrings.get('nickname_available', 'en')), findsOneWidget);
  });

  testWidgets('sign up submits the chosen nickname', (tester) async {
    final auth = FakeAuthRepository();

    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: auth),
    );

    await tester.tap(find.text(AppStrings.get('no_account_sign_up', 'en')));
    await tester.pump();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ada Lovelace');
    await tester.enterText(find.byKey(const Key('nickname-field')), 'ada');
    await tester.enterText(fields.at(2), 'ada@travl.app');
    await tester.enterText(fields.at(3), 'secret1');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    await tester.tap(find.text(AppStrings.get('sign_up', 'en')));
    await tester.pumpAndSettle();

    expect(auth.signUpCalls, 1);
    expect(auth.lastSignUpNickname, 'ada');
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('switching to sign up clears a nickname typed on login',
      (tester) async {
    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: FakeAuthRepository()),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'ada.lovelace');
    await tester.tap(find.text(AppStrings.get('no_account_sign_up', 'en')));
    await tester.pump();

    expect(find.text('ada.lovelace'), findsNothing);
    expect(find.byKey(const Key('nickname-field')), findsOneWidget);
  });

  testWidgets('login accepts a nickname instead of an email', (tester) async {
    final auth = FakeAuthRepository();

    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: auth),
    );

    expect(find.text(AppStrings.get('email_or_nickname', 'en')), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'ada');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret');
    await tester.tap(find.text(AppStrings.get('sign_in', 'en')));
    await tester.pumpAndSettle();

    expect(auth.signInCalls, 1);
    expect(auth.lastSignInIdentifier, 'ada');
    expect(find.text('home'), findsOneWidget);
  });
}
