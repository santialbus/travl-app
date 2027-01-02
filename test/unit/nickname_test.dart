import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/utils/nickname.dart';
import 'package:travl/features/auth/domain/nickname_service.dart';
import 'package:travl/features/auth/domain/nickname_store.dart';

import '../helpers/memory_nickname_store.dart';

void main() {
  group('normalize and validate', () {
    test('stores and compares lowercase', () {
      expect(Nickname.normalize('  Ada_1 '), 'ada_1');
      expect(Nickname.isValid('Ada_1'), isTrue);
    });

    test('accepts allowed charset and length', () {
      expect(Nickname.validate('abc'), isNull);
      expect(Nickname.validate('a.b_9'), isNull);
      expect(Nickname.validate('a' * 20), isNull);
    });

    test('rejects short, long, and invalid characters', () {
      expect(Nickname.validate(''), 'required');
      expect(Nickname.validate('ab'), 'too_short');
      expect(Nickname.validate('a' * 21), 'too_long');
      expect(Nickname.validate('ab-c'), 'invalid_chars');
      expect(Nickname.validate('ab c'), 'invalid_chars');
      expect(Nickname.validate('ábaco'), 'invalid_chars');
    });

    test('rejects leading, trailing, and consecutive dots', () {
      expect(Nickname.validate('.abc'), 'edge_dot');
      expect(Nickname.validate('abc.'), 'edge_dot');
      expect(Nickname.validate('ab..c'), 'consecutive_dots');
    });

    test('rejects reserved nicknames case-insensitively', () {
      expect(Nickname.validate('Admin'), 'reserved');
      expect(Nickname.validate('travl'), 'reserved');
      expect(Nickname.validate('support'), 'reserved');
    });
  });

  group('email prefix backfill', () {
    test('sanitizes the local part of an email', () {
      expect(
        Nickname.sanitizeEmailPrefix('Juan.Perez+tag@mail.com'),
        'juan.pereztag',
      );
      expect(Nickname.sanitizeEmailPrefix('a-b c@mail.com'), 'abc');
      expect(Nickname.sanitizeEmailPrefix('juan+trip@mail.com'), 'juantrip');
      expect(Nickname.sanitizeEmailPrefix('...Hi...@mail.com'), 'hi0');
    });

    test('pads short prefixes and truncates long ones', () {
      expect(Nickname.sanitizeEmailPrefix('al@mail.com'), 'al0');
      expect(
        Nickname.sanitizeEmailPrefix('abcdefghijklmnopqrstuvwxyz@mail.com'),
        'abcdefghijklmnopqrst',
      );
    });

    test('replaces reserved prefixes with a fallback base', () {
      expect(Nickname.sanitizeEmailPrefix('admin@mail.com'), 'user');
    });

    test('appends numbers when the base nick is taken', () async {
      final taken = {'juan', 'juan2'};
      final nick = await Nickname.allocate(
        base: 'juan',
        isTaken: (candidate) async => taken.contains(candidate),
      );
      expect(nick, 'juan3');
    });

    test('keeps suffixed nicks within 20 characters', () {
      final nick = Nickname.candidateAt('abcdefghijklmnopqrst', 1);
      expect(nick.length, lessThanOrEqualTo(20));
      expect(nick.endsWith('2'), isTrue);
      expect(Nickname.isValid(nick), isTrue);
    });
  });

  group('login identifier routing', () {
    test('treats values with @ as email', () {
      final identifier = LoginIdentifier.parse('  Ada@Travl.app ');
      expect(identifier.isEmail, isTrue);
      expect(identifier.value, 'Ada@Travl.app');
    });

    test('treats values without @ as nickname', () {
      final identifier = LoginIdentifier.parse('  Ada_1 ');
      expect(identifier.isNickname, isTrue);
      expect(identifier.value, 'ada_1');
    });
  });

  group('claim, change, and unknown nick login', () {
    late MemoryNicknameStore store;
    late NicknameService service;

    setUp(() {
      store = MemoryNicknameStore();
      service = NicknameService(store);
    });

    test('claims a nick and writes user plus public profile', () async {
      final claimed = await service.claim(
        uid: 'u1',
        email: 'ada@travl.app',
        nick: 'Ada',
      );

      expect(claimed, 'ada');
      expect(store.usernames['ada'], {'uid': 'u1', 'email': 'ada@travl.app'});
      expect(store.userNicks['u1'], 'ada');
      expect(store.profileNicks['u1'], 'ada');
    });

    test('changing a nick releases the old one atomically', () async {
      await service.claim(uid: 'u1', email: 'ada@travl.app', nick: 'ada');
      await service.claim(
        uid: 'u1',
        email: 'ada@travl.app',
        nick: 'ada.lovelace',
        previousNick: 'ada',
      );

      expect(store.usernames.containsKey('ada'), isFalse);
      expect(store.usernames['ada.lovelace']?['uid'], 'u1');
      expect(store.userNicks['u1'], 'ada.lovelace');
      expect(store.profileNicks['u1'], 'ada.lovelace');
    });

    test('cannot claim a nick owned by someone else', () async {
      await service.claim(uid: 'u1', email: 'ada@travl.app', nick: 'ada');

      expect(
        () => service.claim(uid: 'u2', email: 'bob@travl.app', nick: 'ada'),
        throwsA(isA<NicknameTakenException>()),
      );
    });

    test('backfills from email prefix and skips collisions', () async {
      await service.claim(uid: 'other', email: 'x@travl.app', nick: 'juan');
      store.userNicks['u2'] = null;

      final nick = await service.ensureNickname(
        uid: 'u2',
        email: 'juan@travl.app',
      );

      expect(nick, 'juan2');
      expect(store.userNicks['u2'], 'juan2');
    });

    test('unknown nick login throws without revealing the miss', () async {
      expect(
        () => service.resolveLoginEmail('missingnick'),
        throwsA(isA<UnknownNicknameException>()),
      );
    });

    test('ensureNickname is a no-op when the user already owns the nick',
        () async {
      await service.claim(uid: 'u1', email: 'ada@travl.app', nick: 'ada');
      final writesAfterClaim = store.claimWrites;

      final nick = await service.ensureNickname(
        uid: 'u1',
        email: 'ada@travl.app',
      );

      expect(nick, 'ada');
      expect(store.claimWrites, writesAfterClaim);
      expect(store.usernames['ada']?['uid'], 'u1');
    });

    test('claiming an already owned nick does not rewrite the username doc',
        () async {
      await service.claim(uid: 'u1', email: 'ada@travl.app', nick: 'ada');
      store.claimWrites = 0;

      await store.claim(uid: 'u1', email: 'ada@travl.app', nick: 'ada');

      expect(store.usernames['ada'], {'uid': 'u1', 'email': 'ada@travl.app'});
      expect(store.userNicks['u1'], 'ada');
    });

    test('known nick login resolves to the stored email', () async {
      await service.claim(uid: 'u1', email: 'ada@travl.app', nick: 'ada');
      expect(await service.resolveLoginEmail('Ada'), 'ada@travl.app');
      expect(await service.resolveLoginEmail('ada@travl.app'), 'ada@travl.app');
    });
  });
}
