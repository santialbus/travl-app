/// Persistence boundary for nickname claim, lookup, and backfill.
abstract class NicknameStore {
  Future<Map<String, dynamic>?> getUsername(String nick);

  Future<String?> currentNickname(String uid);

  Future<void> claim({
    required String uid,
    required String email,
    required String nick,
    String? previousNick,
    bool onlyIfMissing = false,
  });
}

class NicknameTakenException implements Exception {
  final String nick;
  const NicknameTakenException(this.nick);

  @override
  String toString() => 'NicknameTakenException($nick)';
}

class NicknameInvalidException implements Exception {
  final String code;
  const NicknameInvalidException(this.code);

  @override
  String toString() => 'NicknameInvalidException($code)';
}

class UnknownNicknameException implements Exception {
  const UnknownNicknameException();

  @override
  String toString() => 'UnknownNicknameException';
}
