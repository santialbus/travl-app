import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/constants/firebase_constants.dart';
import 'package:travl/features/auth/data/models/user_model.dart';
import 'package:travl/features/auth/domain/nickname_service.dart';

import '../helpers/memory_nickname_store.dart';

void main() {
  group('sign-up / first-launch null profile race', () {
    test('stub users/{uid} with only a nickname is not a signed-in profile', () {
      // This is the document the nickname claim used to create when it raced
      // ahead of the full profile write. Parsing it with createdAt! threw
      // "Unexpected null value" and the home screen showed that error.
      final stub = <String, dynamic>{
        FirebaseConstants.userNicknameField: 'grace',
      };

      expect(UserModel.isCompleteAuthProfile(stub), isFalse);
      expect(UserModel.isCompleteAuthProfile(null), isFalse);
      expect(
        () => UserModel.fromMap(stub, id: 'uid-grace'),
        returnsNormally,
      );

      final parsed = UserModel.fromMap(stub, id: 'uid-grace');
      expect(parsed.createdAt, isNotNull);
      expect(parsed.email, '');
      expect(parsed.nickname, 'grace');
    });

    test('email/password sign-up profile without a nick is complete', () {
      final profile = UserModel.fromFirebaseUser(
        uid: 'uid-1',
        name: 'Katherine Johnson',
        email: 'katherine@travl.app',
      ).toMap();

      expect(UserModel.isCompleteAuthProfile(profile), isTrue);
      expect(UserModel.fromMap(profile, id: 'uid-1').nickname, isNull);
    });

    test('Google sign-in profile without a nick is complete', () {
      final profile = UserModel.fromFirebaseUser(
        uid: 'uid-google',
        name: 'Ada Lovelace',
        email: 'ada@travl.app',
        photoUrl: 'https://example.com/ada.png',
      ).toMap();

      expect(UserModel.isCompleteAuthProfile(profile), isTrue);
      expect(profile[FirebaseConstants.userNicknameField], isNull);
    });

    test('existing user without a nickname is complete and ready to backfill',
        () async {
      final existing = <String, dynamic>{
        FirebaseConstants.userIdField: 'uid-legacy',
        FirebaseConstants.userNameField: 'Juan',
        FirebaseConstants.userEmailField: 'juan@travl.app',
        FirebaseConstants.userCreatedAtField: DateTime.utc(2026, 1, 1),
      };

      expect(UserModel.isCompleteAuthProfile(existing), isTrue);
      final user = UserModel.fromMap(existing, id: 'uid-legacy');
      expect(user.nickname, isNull);

      final store = MemoryNicknameStore();
      store.userNicks['uid-legacy'] = null;
      final nick = await NicknameService(store).ensureNickname(
        uid: 'uid-legacy',
        email: user.email,
      );

      expect(nick, 'juan');
      expect(store.userNicks['uid-legacy'], 'juan');
      expect(store.profileNicks['uid-legacy'], 'juan');
    });

    test('Google user without a nick gets one from the email prefix', () async {
      final store = MemoryNicknameStore();
      final nick = await NicknameService(store).ensureNickname(
        uid: 'uid-google',
        email: 'ada.lovelace@gmail.com',
      );

      expect(nick, 'ada.lovelace');
      expect(store.usernames['ada.lovelace']?['uid'], 'uid-google');
    });
  });
}
