import 'dart:async';

import 'package:travl/features/auth/domain/entities/user_avatar.dart';
import 'package:travl/features/auth/domain/entities/user_entity.dart';
import 'package:travl/features/auth/domain/repositories/auth_repository.dart';
import 'package:travl/features/trip/domain/entities/day_entity.dart';
import 'package:travl/features/trip/domain/entities/trip_entity.dart';
import 'package:travl/features/trip/domain/repositories/trip_repository.dart';

import 'fixtures.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.currentUser});

  UserEntity? currentUser;
  String? nextErrorCode;
  int signInCalls = 0;
  int signUpCalls = 0;

  final _controller = StreamController<UserEntity?>.broadcast();

  @override
  Future<UserEntity?> getCurrentUser() async => currentUser;

  @override
  Stream<UserEntity?> authStateChanges() async* {
    yield currentUser;
    yield* _controller.stream;
  }

  @override
  Future<UserEntity> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    signInCalls++;
    if (nextErrorCode != null) {
      throw Exception(nextErrorCode);
    }
    currentUser = testUser(email: email);
    _controller.add(currentUser);
    return currentUser!;
  }

  @override
  Future<UserEntity> signUpWithEmailPassword({
    required String email,
    required String password,
    required String name,
  }) async {
    signUpCalls++;
    if (nextErrorCode != null) {
      throw Exception(nextErrorCode);
    }
    currentUser = testUser(email: email, name: name);
    _controller.add(currentUser);
    return currentUser!;
  }

  @override
  Future<UserEntity> signInWithGoogle() async {
    currentUser = testUser();
    _controller.add(currentUser);
    return currentUser!;
  }

  @override
  Future<void> signOut() async {
    currentUser = null;
    _controller.add(null);
  }

  @override
  Future<void> updateDisplayName(String name) async {}

  @override
  Future<void> updatePassword(
    String currentPassword,
    String newPassword,
  ) async {}

  @override
  Future<void> updatePreferredCurrency(String currency) async {}

  @override
  Future<void> updateAvatar(UserAvatar? avatar) async {}

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  Future<void> dispose() => _controller.close();
}

class FakeTripRepository implements TripRepository {
  FakeTripRepository({TripEntity? trip}) : trip = trip ?? testTrip();

  TripEntity trip;
  String? joinError;
  int createCalls = 0;
  int joinCalls = 0;
  String? lastJoinCode;

  @override
  Future<TripEntity> createTrip({
    required String name,
    required String destination,
    required DateTime startDate,
    required DateTime endDate,
    required String ownerId,
  }) async {
    createCalls++;
    trip = testTrip(
      name: name,
      destination: destination,
      startDate: startDate,
      endDate: endDate,
      ownerId: ownerId,
    );
    return trip;
  }

  @override
  Stream<List<TripEntity>> getUserTrips(String userId) async* {
    yield [trip];
  }

  @override
  Future<TripEntity> getTrip(String tripId) async => trip;

  @override
  Stream<TripEntity> getTripStream(String tripId) async* {
    yield trip;
  }

  @override
  Future<TripEntity> joinTripByCode(String inviteCode, String userId) async {
    joinCalls++;
    lastJoinCode = inviteCode;
    if (joinError != null) {
      throw Exception(joinError);
    }
    return trip;
  }

  @override
  Stream<List<DayEntity>> getTripDays(String tripId) async* {
    yield const [];
  }

  @override
  Future<void> updateTrip({
    required String tripId,
    required String name,
    required String destination,
    required DateTime startDate,
    required DateTime endDate,
  }) async {}

  @override
  Future<void> deleteTrip(String tripId) async {}

  @override
  Future<void> leaveTrip(String tripId, String userId) async {}

  @override
  Future<void> updateMemberRole({
    required String tripId,
    required String userId,
    required String newRole,
  }) async {}
}
