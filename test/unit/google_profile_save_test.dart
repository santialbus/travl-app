import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/constants/firebase_constants.dart';
import 'package:travl/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:travl/features/auth/domain/google_auth.dart';
import 'package:travl/features/auth/domain/nickname_service.dart';

import '../helpers/fake_google_auth_client.dart';
import '../helpers/memory_nickname_store.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FakeGoogleAuthClient googleAuth;
  late MemoryNicknameStore nicknames;
  late AuthRemoteDataSource dataSource;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    googleAuth = FakeGoogleAuthClient();
    nicknames = MemoryNicknameStore();
    dataSource = AuthRemoteDataSource(
      firestore: firestore,
      googleAuthClient: googleAuth,
      nicknameService: NicknameService(nicknames),
    );
  });

  test('new Google user writes profile, public profile, and nickname', () async {
    googleAuth.nextUser = const FederatedAuthUser(
      uid: 'uid-google',
      name: 'Ada Lovelace',
      email: 'ada.lovelace@gmail.com',
      photoUrl: 'https://example.com/ada.png',
    );

    final user = await dataSource.signInWithGoogle();

    final profile = await firestore
        .collection(FirebaseConstants.usersCollection)
        .doc('uid-google')
        .get();
    final publicProfile = await firestore
        .collection(FirebaseConstants.publicProfilesCollection)
        .doc('uid-google')
        .get();

    expect(user.email, 'ada.lovelace@gmail.com');
    expect(user.nickname, 'ada.lovelace');
    expect(profile.data()?[FirebaseConstants.userEmailField],
        'ada.lovelace@gmail.com');
    expect(profile.data()?[FirebaseConstants.userNameField], 'Ada Lovelace');
    expect(
      publicProfile.data()?[FirebaseConstants.userNameField],
      'Ada Lovelace',
    );
    expect(nicknames.usernames['ada.lovelace']?['uid'], 'uid-google');
    expect(nicknames.userNicks['uid-google'], 'ada.lovelace');
    expect(nicknames.profileNicks['uid-google'], 'ada.lovelace');
  });

  test('existing Google user updates profile and keeps an owned nickname',
      () async {
    await firestore.collection(FirebaseConstants.usersCollection).doc('uid-1').set({
      FirebaseConstants.userIdField: 'uid-1',
      FirebaseConstants.userNameField: 'Old Name',
      FirebaseConstants.userEmailField: 'ada@travl.app',
      FirebaseConstants.userNicknameField: 'ada',
      FirebaseConstants.userPhotoUrlField: null,
      FirebaseConstants.userTripsOwnedField: <String>[],
      FirebaseConstants.userTripsJoinedField: <String>[],
      FirebaseConstants.userPreferredCurrencyField: 'EUR',
    });
    await firestore
        .collection(FirebaseConstants.publicProfilesCollection)
        .doc('uid-1')
        .set({
      FirebaseConstants.userNameField: 'Old Name',
      FirebaseConstants.userNicknameField: 'ada',
    });
    nicknames.usernames['ada'] = {'uid': 'uid-1', 'email': 'ada@travl.app'};
    nicknames.userNicks['uid-1'] = 'ada';
    nicknames.profileNicks['uid-1'] = 'ada';
    nicknames.claimWrites = 0;

    googleAuth.nextUser = const FederatedAuthUser(
      uid: 'uid-1',
      name: 'Ada Lovelace',
      email: 'ada@travl.app',
      photoUrl: 'https://example.com/ada.png',
    );

    final user = await dataSource.signInWithGoogle();
    final profile = await firestore
        .collection(FirebaseConstants.usersCollection)
        .doc('uid-1')
        .get();

    expect(user.nickname, 'ada');
    expect(profile.data()?[FirebaseConstants.userNameField], 'Ada Lovelace');
    expect(profile.data()?[FirebaseConstants.userEmailField], 'ada@travl.app');
    expect(profile.data()?[FirebaseConstants.userNicknameField], 'ada');
    expect(nicknames.claimWrites, 0);
    expect(nicknames.usernames['ada'], {'uid': 'uid-1', 'email': 'ada@travl.app'});
  });

  test('redirect completion saves a new Google profile', () async {
    googleAuth.nextRedirectUser = const FederatedAuthUser(
      uid: 'uid-redirect',
      name: 'Grace Hopper',
      email: 'grace@travl.app',
    );

    final user = await dataSource.completeGoogleRedirectSignIn();
    final profile = await firestore
        .collection(FirebaseConstants.usersCollection)
        .doc('uid-redirect')
        .get();

    expect(user?.nickname, 'grace');
    expect(profile.data()?[FirebaseConstants.userEmailField], 'grace@travl.app');
    expect(nicknames.usernames['grace']?['uid'], 'uid-redirect');
  });

  test('password link after account-exists saves the profile', () async {
    googleAuth.nextError = AccountLinkRequiredException(
      email: 'ada@travl.app',
      credential: GoogleAuthProvider.credential(
        idToken: 'google-id-token',
        accessToken: 'google-access-token',
      ),
    );
    googleAuth.nextLinkedUser = const FederatedAuthUser(
      uid: 'uid-linked',
      name: 'Ada Lovelace',
      email: 'ada@travl.app',
    );

    await expectLater(
      dataSource.signInWithGoogle(),
      throwsA(isA<AccountLinkRequiredException>()),
    );

    final user = await dataSource.linkGoogleAccountWithPassword('secret');
    final profile = await firestore
        .collection(FirebaseConstants.usersCollection)
        .doc('uid-linked')
        .get();

    expect(googleAuth.lastLinkedEmail, 'ada@travl.app');
    expect(googleAuth.lastLinkedPassword, 'secret');
    expect(user.nickname, 'ada');
    expect(profile.data()?[FirebaseConstants.userEmailField], 'ada@travl.app');
  });
}
