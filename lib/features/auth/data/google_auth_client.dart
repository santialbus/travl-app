import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/google_auth.dart';
import 'ios_standalone_pwa.dart';

abstract class GoogleAuthClient {
  Future<FederatedAuthUser> signIn();

  Future<FederatedAuthUser?> completeRedirectSignIn();

  Future<FederatedAuthUser> linkPendingGoogleCredential({
    required String email,
    required String password,
  });

  Future<void> signOut();
}

class FirebaseGoogleAuthClient implements GoogleAuthClient {
  FirebaseGoogleAuthClient({
    required FirebaseAuth auth,
    GoogleSignIn? googleSignIn,
    bool? isWeb,
    bool Function()? preferRedirect,
  })  : _auth = auth,
        _googleSignIn = googleSignIn ?? GoogleSignIn(),
        _isWeb = isWeb ?? kIsWeb,
        _preferRedirect = preferRedirect ?? isIosStandalonePwa;

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  final bool _isWeb;
  final bool Function() _preferRedirect;

  AccountLinkRequiredException? _pendingLink;

  GoogleAuthProvider _provider() {
    final provider = GoogleAuthProvider();
    provider.addScope('email');
    provider.addScope('profile');
    provider.setCustomParameters({'prompt': 'select_account'});
    return provider;
  }

  @override
  Future<FederatedAuthUser> signIn() async {
    if (!_isWeb) {
      return _signInMobile();
    }
    if (_preferRedirect()) {
      return _startRedirect();
    }
    try {
      final credential = await _auth.signInWithPopup(_provider());
      return _fromUserCredential(credential);
    } on FirebaseAuthException catch (e) {
      final code = normalizeAuthCode(e.code);
      if (isGoogleSignInCancelCode(code)) {
        throw const GoogleSignInCancelledException();
      }
      if (shouldFallbackGoogleSignInToRedirect(code)) {
        return _startRedirect();
      }
      _throwMappedAccountExists(e);
    }
  }

  Future<FederatedAuthUser> _startRedirect() async {
    await _auth.signInWithRedirect(_provider());
    throw const GoogleRedirectStartedException();
  }

  Future<FederatedAuthUser> _signInMobile() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw const GoogleSignInCancelledException();
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      try {
        final userCredential = await _auth.signInWithCredential(credential);
        return _fromUserCredential(userCredential);
      } on FirebaseAuthException catch (e) {
        _throwMappedAccountExists(e);
      }
    } on PlatformException catch (e) {
      if (isGoogleSignInCancelCode(e.code)) {
        throw const GoogleSignInCancelledException();
      }
      rethrow;
    }
  }

  @override
  Future<FederatedAuthUser?> completeRedirectSignIn() async {
    if (!_isWeb) return null;

    try {
      final result = await _auth.getRedirectResult();
      final user = result.user;
      if (user == null) return null;
      return _fromFirebaseUser(user);
    } on FirebaseAuthException catch (e) {
      if (isGoogleSignInCancelCode(e.code)) return null;
      _throwMappedAccountExists(e);
    }
  }

  @override
  Future<FederatedAuthUser> linkPendingGoogleCredential({
    required String email,
    required String password,
  }) async {
    final pending = _pendingLink;
    if (pending == null) {
      throw FirebaseAuthException(
        code: 'no-pending-google-credential',
        message: 'No Google credential is waiting to be linked.',
      );
    }

    final signedIn = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = signedIn.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Password sign-in did not return a user.',
      );
    }

    try {
      await user.linkWithCredential(pending.credential);
    } on FirebaseAuthException catch (e) {
      if (normalizeAuthCode(e.code) != 'provider-already-linked') {
        rethrow;
      }
    }

    _pendingLink = null;
    return _fromFirebaseUser(_auth.currentUser ?? user);
  }

  @override
  Future<void> signOut() async {
    _pendingLink = null;
    if (_isWeb) return;
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Firebase sign-out is the source of truth; plugin failures must not
      // keep the session alive.
    }
  }

  Never _throwMappedAccountExists(FirebaseAuthException e) {
    if (normalizeAuthCode(e.code) != googleAccountExistsCode) {
      throw e;
    }
    final email = e.email;
    final credential = e.credential;
    if (email == null || email.isEmpty || credential == null) {
      throw e;
    }
    final pending = AccountLinkRequiredException(
      email: email,
      credential: credential,
    );
    _pendingLink = pending;
    throw pending;
  }

  FederatedAuthUser _fromUserCredential(UserCredential credential) {
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Google sign-in did not return a user.',
      );
    }
    return _fromFirebaseUser(user);
  }

  FederatedAuthUser _fromFirebaseUser(User user) {
    return FederatedAuthUser(
      uid: user.uid,
      name: user.displayName ?? 'User',
      email: user.email ?? '',
      photoUrl: user.photoURL,
    );
  }
}
