import '../../../core/utils/nickname.dart';
import 'nickname_store.dart';

class NicknameService {
  final NicknameStore store;

  const NicknameService(this.store);

  Future<bool> isAvailable(String nick, {String? currentUid}) async {
    final normalized = Nickname.normalize(nick);
    if (!Nickname.isValid(normalized)) return false;

    final doc = await store.getUsername(normalized);
    if (doc == null) return true;
    return currentUid != null && doc['uid'] == currentUid;
  }

  /// Email stays as-is; a nick is resolved through `usernames/{nick}`.
  Future<String> resolveLoginEmail(String emailOrNick) async {
    final identifier = LoginIdentifier.parse(emailOrNick);
    if (identifier.isEmail) return identifier.value;
    return emailForNickname(identifier.value);
  }

  Future<String> emailForNickname(String nick) async {
    final normalized = Nickname.normalize(nick);
    if (!Nickname.isValid(normalized)) {
      throw const UnknownNicknameException();
    }

    final doc = await store.getUsername(normalized);
    final email = doc?['email'];
    if (email is! String || email.isEmpty) {
      throw const UnknownNicknameException();
    }
    return email;
  }

  Future<String> claim({
    required String uid,
    required String email,
    required String nick,
    String? previousNick,
    bool onlyIfMissing = false,
  }) async {
    final normalized = Nickname.normalize(nick);
    final error = Nickname.validate(normalized);
    if (error != null) {
      throw NicknameInvalidException(error);
    }

    final previous =
        previousNick == null ? null : Nickname.normalize(previousNick);
    if (previous == normalized) return normalized;

    await store.claim(
      uid: uid,
      email: email,
      nick: normalized,
      previousNick: previous?.isEmpty == true ? null : previous,
      onlyIfMissing: onlyIfMissing,
    );
    return normalized;
  }

  /// Assign a unique nick from the email prefix when the user has none.
  Future<String> ensureNickname({
    required String uid,
    required String email,
  }) async {
    final existing = await store.currentNickname(uid);
    if (existing != null && Nickname.isValid(existing)) {
      final owned = await store.getUsername(Nickname.normalize(existing));
      if (owned != null && owned['uid'] == uid) {
        return Nickname.normalize(existing);
      }
    }

    final base = Nickname.sanitizeEmailPrefix(email);
    Object? lastError;

    for (var attempt = 0; attempt < 1000; attempt++) {
      final candidate = Nickname.candidateAt(base, attempt);
      if (!Nickname.isValid(candidate)) continue;

      try {
        final claimed = await claim(
          uid: uid,
          email: email,
          nick: candidate,
          onlyIfMissing: true,
        );
        final current = await store.currentNickname(uid);
        return current ?? claimed;
      } on NicknameTakenException catch (error) {
        lastError = error;
      }
    }

    throw StateError('Could not assign a nickname: $lastError');
  }
}
