import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../domain/nickname_store.dart';

class NicknameRemoteDataSource implements NicknameStore {
  final FirebaseFirestore _firestore;

  NicknameRemoteDataSource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _usernames =>
      _firestore.collection(FirebaseConstants.usernamesCollection);

  @override
  Future<Map<String, dynamic>?> getUsername(String nick) async {
    final doc = await _usernames.doc(nick).get();
    if (!doc.exists) return null;
    return doc.data();
  }

  @override
  Future<String?> currentNickname(String uid) async {
    final doc = await _firestore
        .collection(FirebaseConstants.usersCollection)
        .doc(uid)
        .get();
    final nick = doc.data()?[FirebaseConstants.userNicknameField];
    if (nick is String && nick.isNotEmpty) return nick;
    return null;
  }

  @override
  Future<void> claim({
    required String uid,
    required String email,
    required String nick,
    String? previousNick,
    bool onlyIfMissing = false,
  }) async {
    final userRef =
        _firestore.collection(FirebaseConstants.usersCollection).doc(uid);
    final profileRef = _firestore
        .collection(FirebaseConstants.publicProfilesCollection)
        .doc(uid);
    final newRef = _usernames.doc(nick);
    final oldRef = previousNick == null || previousNick == nick
        ? null
        : _usernames.doc(previousNick);

    await _firestore.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      if (!userSnap.exists ||
          userSnap.data()?[FirebaseConstants.userEmailField] == null) {
        throw StateError('User profile is not ready for a nickname claim');
      }

      final existingNick = userSnap.data()?[FirebaseConstants.userNicknameField];
      if (onlyIfMissing &&
          existingNick is String &&
          existingNick.isNotEmpty) {
        return;
      }

      final newSnap = await tx.get(newRef);
      if (newSnap.exists) {
        final owner = newSnap.data()?['uid'];
        if (owner != uid) {
          throw NicknameTakenException(nick);
        }
        // Already owned: never rewrite usernames/{nick} (updates are denied).
        if (existingNick != nick) {
          tx.set(
            userRef,
            {FirebaseConstants.userNicknameField: nick},
            SetOptions(merge: true),
          );
          tx.set(
            profileRef,
            {FirebaseConstants.userNicknameField: nick},
            SetOptions(merge: true),
          );
        }
        return;
      }

      if (oldRef != null) {
        final oldSnap = await tx.get(oldRef);
        if (oldSnap.exists && oldSnap.data()?['uid'] != uid) {
          throw StateError('Cannot release a nickname owned by someone else');
        }
        if (oldSnap.exists) {
          tx.delete(oldRef);
        }
      }

      tx.set(newRef, {
        'uid': uid,
        'email': email,
      });
      tx.set(
        userRef,
        {FirebaseConstants.userNicknameField: nick},
        SetOptions(merge: true),
      );
      tx.set(
        profileRef,
        {FirebaseConstants.userNicknameField: nick},
        SetOptions(merge: true),
      );
    });
  }
}
