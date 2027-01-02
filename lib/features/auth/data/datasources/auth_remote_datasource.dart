import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:travl/features/auth/domain/entities/user_avatar.dart';
import '../../../../core/utils/firestore_errors.dart';
import '../../../../core/utils/nickname.dart';
import '../../domain/google_auth.dart';
import '../../domain/nickname_service.dart';
import '../../domain/nickname_store.dart';
import '../google_auth_client.dart';
import '../models/user_model.dart';
import '../../../../core/constants/firebase_constants.dart';
import 'nickname_remote_datasource.dart';

class AuthRemoteDataSource {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleAuthClient _googleAuthClient;
  final NicknameService _nicknames;
  AccountLinkRequiredException? _pendingGoogleLink;

  AuthRemoteDataSource({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
    GoogleAuthClient? googleAuthClient,
    NicknameService? nicknameService,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleAuthClient = googleAuthClient ??
            FirebaseGoogleAuthClient(
              auth: firebaseAuth ?? FirebaseAuth.instance,
              googleSignIn: googleSignIn,
            ),
        _nicknames = nicknameService ??
            NicknameService(
              NicknameRemoteDataSource(
                firestore: firestore ?? FirebaseFirestore.instance,
              ),
            );

  NicknameService get nicknames => _nicknames;

  // Get current user
  Future<UserModel?> getCurrentUser() async {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser == null) return null;

    final userDoc = await _firestore
        .collection(FirebaseConstants.usersCollection)
        .doc(firebaseUser.uid)
        .get();

    final user = UserModel.tryFromAuthSnapshot(userDoc);
    if (user == null) return null;

    return _withEnsuredNickname(user, email: firebaseUser.email);
  }

  // Sign in with Google
  Future<UserModel> signInWithGoogle() async {
    try {
      final signedIn = await _googleAuthClient.signIn();
      return await _completeFederatedUser(signedIn);
    } on AccountLinkRequiredException catch (e) {
      _pendingGoogleLink = e;
      rethrow;
    }
  }

  /// Completes a Google redirect started on web (iOS standalone PWA fallback).
  Future<UserModel?> completeGoogleRedirectSignIn() async {
    try {
      final signedIn = await _googleAuthClient.completeRedirectSignIn();
      if (signedIn == null) return null;
      return await _completeFederatedUser(signedIn);
    } on AccountLinkRequiredException catch (e) {
      _pendingGoogleLink = e;
      rethrow;
    }
  }

  Future<UserModel> linkGoogleAccountWithPassword(String password) async {
    final pending = _pendingGoogleLink;
    if (pending == null) {
      throw FirebaseAuthException(
        code: 'no-pending-google-credential',
        message: 'No Google credential is waiting to be linked.',
      );
    }

    final signedIn = await _googleAuthClient.linkPendingGoogleCredential(
      email: pending.email,
      password: password,
    );
    _pendingGoogleLink = null;
    return await _completeFederatedUser(signedIn);
  }

  Future<UserModel> _completeFederatedUser(FederatedAuthUser signedIn) async {
    final userModel = UserModel.fromFirebaseUser(
      uid: signedIn.uid,
      name: signedIn.name,
      email: signedIn.email,
      photoUrl: signedIn.photoUrl,
    );

    await _saveUserToFirestore(userModel);
    return await _withEnsuredNickname(userModel, email: signedIn.email);
  }

  // Sign in with email/password or nickname/password
  Future<UserModel> signInWithEmailPassword(
      String emailOrNick, String password) async {
    try {
      final email = await resolveLoginEmail(emailOrNick);

      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final firebaseUser = userCredential.user!;

      // Get user from Firestore
      final userDoc = await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(firebaseUser.uid)
          .get();

      // ✅ FIX: Si el documento no existe, créalo
      final existing = UserModel.tryFromAuthSnapshot(userDoc);
      if (existing == null) {
        final userModel = UserModel.fromFirebaseUser(
          uid: firebaseUser.uid,
          name: firebaseUser.displayName ?? email.split('@')[0],
          email: firebaseUser.email!,
          photoUrl: firebaseUser.photoURL,
        );

        await _saveUserToFirestore(userModel);
        return await _withEnsuredNickname(userModel, email: firebaseUser.email);
      }

      return await _withEnsuredNickname(existing, email: firebaseUser.email);
    } on FirebaseAuthException {
      rethrow;
    } on UnknownNicknameException {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message: 'Invalid credentials',
      );
    } catch (e) {
      throw Exception('Sign in failed: $e');
    }
  }

  /// Resolve a login field that may be an email or a nickname.
  /// Unknown nicks throw [UnknownNicknameException] so callers can show the
  /// same generic error as a wrong password.
  Future<String> resolveLoginEmail(String emailOrNick) async {
    try {
      return await _nicknames.resolveLoginEmail(emailOrNick);
    } on UnknownNicknameException {
      rethrow;
    } catch (_) {
      throw const UnknownNicknameException();
    }
  }

  // Sign up with Email/Password
  Future<UserModel> signUpWithEmailPassword({
    required String email,
    required String password,
    required String name,
    required String nickname,
  }) async {
    try {
      final normalizedNick = Nickname.normalize(nickname);
      final nickError = Nickname.validate(normalizedNick);
      if (nickError != null) {
        throw NicknameInvalidException(nickError);
      }

      final available = await _nicknames.isAvailable(normalizedNick);
      if (!available) {
        throw NicknameTakenException(normalizedNick);
      }

      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final firebaseUser = userCredential.user!;

      // Update display name
      await firebaseUser.updateDisplayName(name);

      // Create user model
      var userModel = UserModel.fromFirebaseUser(
        uid: firebaseUser.uid,
        name: name,
        email: email,
        photoUrl: null,
      );

      // ✅ MEJORADO: Usar set con merge en lugar de confiar en _saveUserToFirestore
      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(firebaseUser.uid)
          .set(userModel.toFirestore(), SetOptions(merge: true));
      await _publishProfile(
          firebaseUser.uid, {FirebaseConstants.userNameField: name});

      try {
        final previous = await _nicknames.store.currentNickname(firebaseUser.uid);
        final claimed = await _nicknames.claim(
          uid: firebaseUser.uid,
          email: firebaseUser.email ?? email,
          nick: normalizedNick,
          previousNick: previous,
        );
        userModel = userModel.copyWith(nickname: claimed);
      } on NicknameTakenException {
        final claimed = await _nicknames.ensureNickname(
          uid: firebaseUser.uid,
          email: firebaseUser.email ?? email,
        );
        userModel = userModel.copyWith(nickname: claimed);
      }

      return userModel;
    } on FirebaseAuthException {
      rethrow;
    } on NicknameTakenException {
      rethrow;
    } on NicknameInvalidException {
      rethrow;
    } catch (e) {
      throw Exception('Sign up failed: $e');
    }
  }

  // Sign out
  Future<void> signOut() async {
    _pendingGoogleLink = null;
    await _firebaseAuth.signOut();
    await _googleAuthClient.signOut();
  }

  // Auth state changes stream. Listen to the user doc so sign-up navigation
  // and nickname edits show up without requiring a fresh login.
  // The outer stream must survive sign-out: Firestore denies the users/{uid}
  // snapshot once auth is cleared, and that error must not kill later sign-ins.
  Stream<UserModel?> authStateChanges() {
    late final StreamController<UserModel?> controller;
    StreamSubscription<User?>? authSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? profileSub;

    Future<void> stopProfile() async {
      await profileSub?.cancel();
      profileSub = null;
    }

    controller = StreamController<UserModel?>(
      onListen: () {
        authSub = _firebaseAuth.authStateChanges().listen((firebaseUser) async {
          await stopProfile();
          if (firebaseUser == null) {
            if (!controller.isClosed) controller.add(null);
            return;
          }

          profileSub = _firestore
              .collection(FirebaseConstants.usersCollection)
              .doc(firebaseUser.uid)
              .snapshots()
              .listen(
            (userDoc) async {
              try {
                final user = UserModel.tryFromAuthSnapshot(userDoc);
                if (user == null) {
                  if (!controller.isClosed) controller.add(null);
                  return;
                }
                final ensured = await _withEnsuredNickname(
                  user,
                  email: firebaseUser.email,
                );
                if (!controller.isClosed) controller.add(ensured);
              } catch (error, stackTrace) {
                if (isPermissionDenied(error) &&
                    _firebaseAuth.currentUser == null) {
                  if (!controller.isClosed) controller.add(null);
                  return;
                }
                if (!controller.isClosed) {
                  controller.addError(error, stackTrace);
                }
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              if (isPermissionDenied(error)) {
                if (!controller.isClosed) controller.add(null);
                return;
              }
              if (!controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            },
          );
        });
      },
      onCancel: () async {
        await stopProfile();
        await authSub?.cancel();
      },
    );

    return controller.stream;
  }

  /// Lo único que ven otros usuarios: nombre, avatar y nickname.
  Future<void> _publishProfile(String uid, Map<String, dynamic> data) {
    return _firestore
        .collection(FirebaseConstants.publicProfilesCollection)
        .doc(uid)
        .set(data, SetOptions(merge: true));
  }

  // Helper: Save user to Firestore
  Future<void> _saveUserToFirestore(UserModel user) async {
    final userRef =
        _firestore.collection(FirebaseConstants.usersCollection).doc(user.id);

    final userDoc = await userRef.get();
    await _publishProfile(
        user.id, {FirebaseConstants.userNameField: user.name});

    if (!UserModel.isCompleteAuthProfile(UserModel.dataFromSnapshot(userDoc))) {
      // New user, or a nickname stub left by a raced claim.
      await userRef.set(user.toFirestore(), SetOptions(merge: true));
    } else {
      // Existing user - update basic info only
      await userRef.update({
        FirebaseConstants.userNameField: user.name,
        FirebaseConstants.userEmailField: user.email,
        FirebaseConstants.userPhotoUrlField: user.photoUrl,
      });
    }
  }

  Future<UserModel> _withEnsuredNickname(
    UserModel user, {
    String? email,
  }) async {
    if (user.nickname != null && Nickname.isValid(user.nickname)) {
      return user.copyWith(nickname: Nickname.normalize(user.nickname));
    }

    final resolvedEmail = email ?? user.email;
    if (resolvedEmail.isEmpty || user.email.isEmpty) return user;

    try {
      final nick = await _nicknames.ensureNickname(
        uid: user.id,
        email: resolvedEmail,
      );
      return user.copyWith(nickname: nick);
    } catch (_) {
      return user;
    }
  }

  Future<bool> isNicknameAvailable(String nick, {String? currentUid}) {
    return _nicknames.isAvailable(nick, currentUid: currentUid);
  }

  Future<UserModel> updateNickname(String nickname) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) throw Exception('No user logged in');
    if (user.email == null) throw Exception('User email not available');

    final current = await _nicknames.store.currentNickname(user.uid);
    final claimed = await _nicknames.claim(
      uid: user.uid,
      email: user.email!,
      nick: nickname,
      previousNick: current,
    );

    final userDoc = await _firestore
        .collection(FirebaseConstants.usersCollection)
        .doc(user.uid)
        .get();
    return UserModel.fromFirestore(userDoc).copyWith(nickname: claimed);
  }

  // Update display name
  Future<void> updateDisplayName(String name) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) throw Exception('No user logged in');

      // Update in Firebase Auth
      await user.updateDisplayName(name);

      // Update in Firestore
      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(user.uid)
          .update({FirebaseConstants.userNameField: name});
      await _publishProfile(user.uid, {FirebaseConstants.userNameField: name});
    } catch (e) {
      throw Exception('Failed to update name: $e');
    }
  }

  Future<void> updatePassword(
      String currentPassword, String newPassword) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) throw Exception('No user logged in');
      if (user.email == null) throw Exception('User email not available');

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } catch (e) {
      throw Exception('Failed to update password: $e');
    }
  }

  Future<void> updatePreferredCurrency(String currency) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) throw Exception('No user logged in');

      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(user.uid)
          .update({
        FirebaseConstants.userPreferredCurrencyField: currency,
      });
    } catch (e) {
      throw Exception('Failed to update preferred currency: $e');
    }
  }

  Future<void> updateAvatar(UserAvatar? avatar) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) throw Exception('No user logged in');

      final avatarData = avatar == null
          ? {
              FirebaseConstants.userAvatarField: FieldValue.delete(),
            }
          : {
              FirebaseConstants.userAvatarField: {
                'style': avatar.style.name,
                'seed': avatar.seed,
              },
            };

      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(user.uid)
          .update(avatarData);
      await _publishProfile(user.uid, avatarData);
    } catch (e) {
      throw Exception('Failed to update avatar: $e');
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String emailOrNick) async {
    final email = await resolveLoginEmail(emailOrNick);
    await _firebaseAuth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }
}
