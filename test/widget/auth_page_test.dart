import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/auth/domain/google_auth.dart';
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

  testWidgets('Google cancel does not show an error snackbar', (tester) async {
    final auth = FakeAuthRepository()
      ..nextGoogleError = const GoogleSignInCancelledException();

    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: auth),
    );

    await tester.tap(find.text(AppStrings.get('continue_with_google', 'en')));
    await tester.pumpAndSettle();

    expect(auth.googleSignInCalls, 1);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text(AppStrings.get('auth_error_generic', 'en')), findsNothing);
  });

  testWidgets('popup cancel codes do not show a snackbar', (tester) async {
    for (final code in [
      'popup-closed-by-user',
      'cancelled-popup-request',
      'web-context-cancelled',
    ]) {
      final auth = FakeAuthRepository()
        ..nextGoogleError = FirebaseAuthException(code: code);

      await pumpApp(
        tester,
        const AuthPage(),
        overrides: defaultOverrides(authRepository: auth),
      );

      await tester.tap(find.text(AppStrings.get('continue_with_google', 'en')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsNothing, reason: code);
      expect(
        find.text(AppStrings.get('auth_error_generic', 'en')),
        findsNothing,
        reason: code,
      );
    }
  });

  testWidgets('account-exists asks for the password instead of a generic error',
      (tester) async {
    final auth = FakeAuthRepository()
      ..nextGoogleError = AccountLinkRequiredException(
        email: 'ada@travl.app',
        credential: GoogleAuthProvider.credential(
          idToken: 'google-id-token',
          accessToken: 'google-access-token',
        ),
      );

    await pumpApp(
      tester,
      const AuthPage(),
      overrides: defaultOverrides(authRepository: auth),
    );

    await tester.tap(find.text(AppStrings.get('continue_with_google', 'en')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.get('auth_link_google_title', 'en')), findsOneWidget);
    expect(find.text(AppStrings.get('auth_error_generic', 'en')), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });
}
