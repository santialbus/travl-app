import 'package:travl/features/auth/domain/entities/user_avatar.dart';

import '../entities/user_entity.dart';

abstract class AuthRepository {
  // Get current user
  Future<UserEntity?> getCurrentUser();

  // Sign in with Google
  Future<UserEntity> signInWithGoogle();

  /// Completes a web Google redirect, if one is pending.
  Future<UserEntity?> completeGoogleRedirectSignIn();

  /// Signs into the existing password account and links the pending Google credential.
  Future<UserEntity> linkGoogleAccountWithPassword(String password);

  // Sign in with Email/Password
  Future<UserEntity> signInWithEmailPassword(String email, String password);

  // Sign up with Email/Password
  Future<UserEntity> signUpWithEmailPassword({
    required String email,
    required String password,
    required String name,
    required String nickname,
  });

  Future<bool> isNicknameAvailable(String nick, {String? currentUid});

  Future<UserEntity> updateNickname(String nickname);

  // Sign out
  Future<void> signOut();

  // Stream of auth state changes
  Stream<UserEntity?> authStateChanges();

  // Update display name
  Future<void> updateDisplayName(String name);

// Update password
  Future<void> updatePassword(String currentPassword, String newPassword);

  Future<void> updatePreferredCurrency(String currency);

  Future<void> updateAvatar(UserAvatar? avatar);
  // Send password reset email
  Future<void> sendPasswordResetEmail(String email);
}
