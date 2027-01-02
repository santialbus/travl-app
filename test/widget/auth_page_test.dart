import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/auth/presentation/pages/auth_page.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  testWidgets('login shows email required error when fields are empty',
      (tester) async {
    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(
        authRepository: FakeAuthRepository(),
      ),
    );

    await tester.tap(find.text(AppStrings.get('sign_in', 'en')));
    await tester.pump();

    expect(find.text(AppStrings.get('auth_login_required', 'en')), findsOneWidget);
  });

  testWidgets('login shows invalid email error', (tester) async {
    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: FakeAuthRepository()),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'not-an-email@');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret');
    await tester.tap(find.text(AppStrings.get('sign_in', 'en')));
    await tester.pump();

    expect(find.text(AppStrings.get('auth_email_invalid', 'en')), findsOneWidget);
  });

  testWidgets('login shows password required error', (tester) async {
    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: FakeAuthRepository()),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'ada@travl.app');
    await tester.tap(find.text(AppStrings.get('sign_in', 'en')));
    await tester.pump();

    expect(
      find.text(AppStrings.get('auth_password_required', 'en')),
      findsOneWidget,
    );
  });

  testWidgets('sign up requires a name before email', (tester) async {
    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: FakeAuthRepository()),
    );

    await tester.tap(find.text(AppStrings.get('no_account_sign_up', 'en')));
    await tester.pump();

    await tester.tap(find.text(AppStrings.get('sign_up', 'en')));
    await tester.pump();

    expect(find.text(AppStrings.get('auth_name_required', 'en')), findsOneWidget);
  });

  testWidgets('valid login submits through the fake repository', (tester) async {
    final auth = FakeAuthRepository();

    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: auth),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'ada@travl.app');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret');
    await tester.tap(find.text(AppStrings.get('sign_in', 'en')));
    await tester.pumpAndSettle();

    expect(auth.signInCalls, 1);
    expect(find.text('home'), findsOneWidget);
  });
}
