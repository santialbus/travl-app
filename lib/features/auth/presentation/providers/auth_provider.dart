import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:travl/features/auth/domain/entities/user_avatar.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/google_auth.dart';
import '../../domain/nickname_store.dart';
import '../../domain/repositories/auth_repository.dart';

// Data Source Provider
final authDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource();
});

// Repository Provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dataSource = ref.watch(authDataSourceProvider);
  return AuthRepositoryImpl(dataSource);
});

// Completes a pending Google redirect before the session stream starts, so a
// new federated user is written to Firestore before splash reads auth state.
final googleAuthBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.read(authControllerProvider.notifier).completeGoogleRedirect();
});

// Auth State Provider (stream of current user)
final authStateProvider = StreamProvider<UserEntity?>((ref) {
  final bootstrap = ref.watch(googleAuthBootstrapProvider);
  if (bootstrap.isLoading) {
    return Stream<UserEntity?>.multi((_) {});
  }
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges();
});

// Current User Provider
final currentUserProvider = FutureProvider<UserEntity?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.getCurrentUser();
});

// Auth Controller
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthController(repository);
});

// Auth State
class AuthState {
  final bool isLoading;
  final String? error;
  final UserEntity? user;
  final String? pendingGoogleLinkEmail;

  AuthState({
    this.isLoading = false,
    this.error,
    this.user,
    this.pendingGoogleLinkEmail,
  });

  AuthState copyWith({
    bool? isLoading,
    String? error,
    UserEntity? user,
    String? pendingGoogleLinkEmail,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      user: user ?? this.user,
      pendingGoogleLinkEmail:
          pendingGoogleLinkEmail ?? this.pendingGoogleLinkEmail,
    );
  }
}

// Auth Controller
class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthController(this._repository) : super(AuthState());

  String _getErrorCode(Object error) {
    if (error is FirebaseAuthException) {
      return normalizeAuthCode(error.code);
    }
    if (error is AccountLinkRequiredException) {
      return googleAccountExistsCode;
    }
    if (error is NicknameTakenException) {
      return 'nickname-taken';
    }
    if (error is NicknameInvalidException) {
      return 'nickname-invalid';
    }

    return 'unknown';
  }

  bool _isSilentGoogleCancel(Object error) {
    if (error is GoogleSignInCancelledException) return true;
    if (error is GoogleRedirectStartedException) return true;
    if (error is FirebaseAuthException) {
      return isGoogleSignInCancelCode(error.code);
    }
    return false;
  }

  Future<void> completeGoogleRedirect() async {
    try {
      final user = await _repository.completeGoogleRedirectSignIn();
      if (user != null) {
        state = AuthState(user: user);
      }
    } on AccountLinkRequiredException catch (e) {
      state = AuthState(
        error: googleAccountExistsCode,
        pendingGoogleLinkEmail: e.email,
      );
    } catch (e) {
      if (_isSilentGoogleCancel(e)) return;
      state = state.copyWith(
        isLoading: false,
        error: _getErrorCode(e),
      );
    }
  }

  Future<void> signInWithGoogle() async {
    state = AuthState(isLoading: true);
    try {
      final user = await _repository.signInWithGoogle();
      state = AuthState(user: user);
    } on AccountLinkRequiredException catch (e) {
      state = AuthState(
        error: googleAccountExistsCode,
        pendingGoogleLinkEmail: e.email,
      );
    } catch (e) {
      if (_isSilentGoogleCancel(e)) {
        state = AuthState();
        return;
      }
      state = AuthState(
        isLoading: false,
        error: _getErrorCode(e),
      );
    }
  }

  Future<void> linkGoogleAccountWithPassword(String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _repository.linkGoogleAccountWithPassword(password);
      state = AuthState(user: user);
    } catch (e) {
      state = AuthState(
        isLoading: false,
        error: _getErrorCode(e),
        pendingGoogleLinkEmail: state.pendingGoogleLinkEmail,
      );
    }
  }

  void cancelGoogleAccountLink() {
    state = AuthState();
  }

  Future<void> signInWithEmailPassword(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _repository.signInWithEmailPassword(email, password);
      state = state.copyWith(isLoading: false, user: user);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _getErrorCode(e),
      );
    }
  }

  Future<void> signUpWithEmailPassword({
    required String email,
    required String password,
    required String name,
    required String nickname,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _repository.signUpWithEmailPassword(
        email: email,
        password: password,
        name: name,
        nickname: nickname,
      );
      state = state.copyWith(isLoading: false, user: user);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _getErrorCode(e),
      );
    }
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.signOut();
      state = AuthState();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> isNicknameAvailable(String nick, {String? currentUid}) {
    return _repository.isNicknameAvailable(nick, currentUid: currentUid);
  }

  Future<bool> updateNickname(String nickname) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.updateNickname(nickname);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _getErrorCode(e));
      return false;
    }
  }

  Future<bool> updateDisplayName(String name) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.updateDisplayName(name);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> updatePreferredCurrency(String currency) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.updatePreferredCurrency(currency);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> updatePassword(
      String currentPassword, String newPassword) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.updatePassword(currentPassword, newPassword);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> updateAvatar(UserAvatar? avatar) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.updateAvatar(avatar);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      await _repository.sendPasswordResetEmail(email);

      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _getErrorCode(e),
      );
      return false;
    }
  }
}
