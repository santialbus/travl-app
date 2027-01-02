import 'package:travl/features/auth/data/google_auth_client.dart';
import 'package:travl/features/auth/domain/google_auth.dart';

class FakeGoogleAuthClient implements GoogleAuthClient {
  FederatedAuthUser? nextUser;
  Object? nextError;
  FederatedAuthUser? nextRedirectUser;
  Object? nextRedirectError;
  FederatedAuthUser? nextLinkedUser;
  Object? nextLinkError;
  String? lastLinkedEmail;
  String? lastLinkedPassword;
  int signInCalls = 0;
  int redirectCalls = 0;
  int linkCalls = 0;
  int signOutCalls = 0;

  @override
  Future<FederatedAuthUser> signIn() async {
    signInCalls++;
    if (nextError != null) throw nextError!;
    return nextUser!;
  }

  @override
  Future<FederatedAuthUser?> completeRedirectSignIn() async {
    redirectCalls++;
    if (nextRedirectError != null) throw nextRedirectError!;
    return nextRedirectUser;
  }

  @override
  Future<FederatedAuthUser> linkPendingGoogleCredential({
    required String email,
    required String password,
  }) async {
    linkCalls++;
    lastLinkedEmail = email;
    lastLinkedPassword = password;
    if (nextLinkError != null) throw nextLinkError!;
    return nextLinkedUser ?? nextUser!;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}
