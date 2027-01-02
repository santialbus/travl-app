import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:travl/features/auth/data/models/user_model.dart';
import 'package:travl/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:travl/features/auth/domain/google_auth.dart';
import 'package:travl/features/auth/presentation/providers/auth_provider.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';

void main() {
  group('Google cancel and popup codes', () {
    test('recognizes popup and mobile cancel codes', () {
      expect(isGoogleSignInCancelCode('popup-closed-by-user'), isTrue);
      expect(isGoogleSignInCancelCode('cancelled-popup-request'), isTrue);
      expect(isGoogleSignInCancelCode('web-context-cancelled'), isTrue);
      expect(isGoogleSignInCancelCode('auth/popup-closed-by-user'), isTrue);
      expect(isGoogleSignInCancelCode('sign_in_canceled'), isTrue);
      expect(isGoogleSignInCancelCode('network-request-failed'), isFalse);
    });

    test('falls back to redirect when the popup cannot open', () {
      expect(shouldFallbackGoogleSignInToRedirect('popup-blocked'), isTrue);
      expect(
        shouldFallbackGoogleSignInToRedirect(
          'operation-not-supported-in-this-environment',
        ),
        isTrue,
      );
      expect(
        shouldFallbackGoogleSignInToRedirect('popup-closed-by-user'),
        isFalse,
      );
    });
  });

  group('AuthController Google sign-in', () {
    test('cancel leaves no error', () async {
      final repository = FakeAuthRepository()
        ..nextGoogleError = const GoogleSignInCancelledException();
      final controller = AuthController(repository);

      await controller.signInWithGoogle();

      expect(controller.state.error, isNull);
      expect(controller.state.user, isNull);
      expect(controller.state.isLoading, isFalse);
    });

    test('popup cancel codes are not mapped to unknown', () async {
      for (final code in [
        'popup-closed-by-user',
        'cancelled-popup-request',
        'web-context-cancelled',
      ]) {
        final repository = FakeAuthRepository()
          ..nextGoogleError = FirebaseAuthException(code: code);
        final controller = AuthController(repository);

        await controller.signInWithGoogle();

        expect(controller.state.error, isNull, reason: code);
      }
    });

    test('account-exists is not mapped to unknown', () async {
      final repository = FakeAuthRepository()
        ..nextGoogleError = AccountLinkRequiredException(
          email: 'ada@travl.app',
          credential: GoogleAuthProvider.credential(
            idToken: 'google-id-token',
            accessToken: 'google-access-token',
          ),
        );
      final controller = AuthController(repository);

      await controller.signInWithGoogle();

      expect(controller.state.error, googleAccountExistsCode);
      expect(controller.state.error, isNot('unknown'));
      expect(controller.state.pendingGoogleLinkEmail, 'ada@travl.app');
    });

    test('redirect completion signs the user in', () async {
      final repository = FakeAuthRepository()
        ..nextGoogleRedirectUser = testUser();
      final controller = AuthController(repository);

      await controller.completeGoogleRedirect();

      expect(controller.state.user?.id, testUser().id);
      expect(controller.state.error, isNull);
    });
  });

  group('AuthRepositoryImpl Google errors', () {
    test('does not wrap FirebaseAuthException codes', () async {
      final repository = AuthRepositoryImpl(
        _ThrowingGoogleDataSource(
          FirebaseAuthException(code: 'popup-blocked'),
        ),
      );

      expect(
        repository.signInWithGoogle(),
        throwsA(
          isA<FirebaseAuthException>().having(
            (e) => e.code,
            'code',
            'popup-blocked',
          ),
        ),
      );
    });
  });

  group('Google auth strings', () {
    const keys = [
      'auth_error_invalid_credentials_or_google',
      'auth_error_email_in_use_use_google',
      'auth_error_use_google',
      'auth_link_google_title',
      'auth_link_google_body',
      'auth_link_google_confirm',
    ];

    test('exist in every supported language', () {
      for (final key in keys) {
        for (final language in AppStrings.supportedLanguageCodes) {
          final value = AppStrings.get(key, language);
          expect(value, isNot(key), reason: '$key.$language');
          expect(value.trim(), isNotEmpty, reason: '$key.$language');
        }
      }
    });

    test('keep the email placeholder aligned', () {
      for (final language in AppStrings.supportedLanguageCodes) {
        expect(
          AppStrings.get(
            'auth_link_google_body',
            language,
            params: {'email': 'ada@travl.app'},
          ),
          contains('ada@travl.app'),
        );
      }
    });
  });
}

class _ThrowingGoogleDataSource extends AuthRemoteDataSource {
  _ThrowingGoogleDataSource(this.error);

  final Object error;

  @override
  Future<UserModel> signInWithGoogle() async {
    throw error;
  }
}
