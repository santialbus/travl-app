import 'package:firebase_auth/firebase_auth.dart';

/// User closed the Google picker or the browser popup. Not an auth failure.
class GoogleSignInCancelledException implements Exception {
  const GoogleSignInCancelledException();

  @override
  String toString() => 'GoogleSignInCancelledException';
}

/// Web redirect was started; the page will navigate away to Google.
class GoogleRedirectStartedException implements Exception {
  const GoogleRedirectStartedException();

  @override
  String toString() => 'GoogleRedirectStartedException';
}

/// Email is already registered with a different provider (usually password).
class AccountLinkRequiredException implements Exception {
  final String email;
  final AuthCredential credential;

  const AccountLinkRequiredException({
    required this.email,
    required this.credential,
  });

  @override
  String toString() => 'AccountLinkRequiredException($email)';
}

class FederatedAuthUser {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;

  const FederatedAuthUser({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
  });
}

const googleAccountExistsCode = 'account-exists-with-different-credential';

String normalizeAuthCode(String code) {
  return code.startsWith('auth/') ? code.substring(5) : code;
}

bool isGoogleSignInCancelCode(String code) {
  switch (normalizeAuthCode(code)) {
    case 'popup-closed-by-user':
    case 'cancelled-popup-request':
    case 'web-context-cancelled':
    case 'sign_in_canceled':
    case 'sign_in_cancelled':
    case 'ERROR_ABORTED_BY_USER':
      return true;
    default:
      return false;
  }
}

bool shouldFallbackGoogleSignInToRedirect(String code) {
  switch (normalizeAuthCode(code)) {
    case 'popup-blocked':
    case 'operation-not-supported-in-this-environment':
      return true;
    default:
      return false;
  }
}
