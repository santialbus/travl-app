import 'package:travl/features/auth/domain/nickname_store.dart';

class MemoryNicknameStore implements NicknameStore {
  final Map<String, Map<String, dynamic>> usernames = {};
  final Map<String, String?> userNicks = {};
  final Map<String, String?> profileNicks = {};
  int claimWrites = 0;

  @override
  Future<Map<String, dynamic>?> getUsername(String nick) async {
    final doc = usernames[nick];
    if (doc == null) return null;
    return Map<String, dynamic>.from(doc);
  }

  @override
  Future<String?> currentNickname(String uid) async => userNicks[uid];

  @override
  Future<void> claim({
    required String uid,
    required String email,
    required String nick,
    String? previousNick,
    bool onlyIfMissing = false,
  }) async {
    if (onlyIfMissing) {
      final current = userNicks[uid];
      if (current != null && current.isNotEmpty) return;
    }

    final existing = usernames[nick];
    if (existing != null && existing['uid'] != uid) {
      throw NicknameTakenException(nick);
    }
    if (existing != null && existing['uid'] == uid) {
      userNicks[uid] = nick;
      profileNicks[uid] = nick;
      claimWrites++;
      return;
    }

    if (previousNick != null && previousNick != nick) {
      final previous = usernames[previousNick];
      if (previous != null && previous['uid'] != uid) {
        throw StateError('Cannot release a nickname owned by someone else');
      }
      usernames.remove(previousNick);
    }

    usernames[nick] = {'uid': uid, 'email': email};
    userNicks[uid] = nick;
    profileNicks[uid] = nick;
    claimWrites++;
  }
}
