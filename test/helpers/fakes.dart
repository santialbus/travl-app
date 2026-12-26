import 'dart:async';

import 'package:travl/features/auth/domain/entities/user_avatar.dart';
import 'package:travl/features/auth/domain/entities/user_entity.dart';
import 'package:travl/features/auth/domain/repositories/auth_repository.dart';
import 'package:travl/core/services/geocoding_service.dart';
import 'package:travl/core/services/place_search_service.dart';
import 'package:travl/core/utils/maps_urls.dart';
import 'package:travl/features/trip/data/datasources/activity_remote_datasource.dart';
import 'package:travl/features/trip/data/models/activity_model.dart';
import 'package:travl/features/trip/domain/entities/activity_entity.dart';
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

class FakePlaceSearchService implements PlaceSearchService {
  FakePlaceSearchService({
    this.results = const [],
    this.error,
    this.delay = Duration.zero,
  });

  List<GeocodingResult> results;
  Object? error;
  Duration delay;
  int searchCalls = 0;
  String? lastQuery;

  @override
  Future<List<GeocodingResult>> search(String query) async {
    searchCalls++;
    lastQuery = query;
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (error != null) {
      throw error!;
    }
    return results;
  }
}

class FakeActivityRemoteDataSource extends ActivityRemoteDataSource {
  Map<String, dynamic>? lastCreate;
  Map<String, dynamic>? lastUpdate;

  @override
  Future<ActivityModel> createActivity({
    required String tripId,
    required String dayId,
    required String title,
    required ActivityType type,
    String? description,
    DateTime? time,
    String? locationName,
    double? latitude,
    double? longitude,
    required String createdBy,
    String? flightNumber,
    String? trainNumber,
    String? transportCompany,
    String? bookingReference,
  }) async {
    lastCreate = {
      'tripId': tripId,
      'dayId': dayId,
      'title': title,
      'locationName': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'mapsUrl': MapsUrls.hasMapTarget(
        locationName: locationName,
        latitude: latitude,
        longitude: longitude,
      )
          ? MapsUrls.googleMapsSearch(
              query: locationName,
              latitude: latitude,
              longitude: longitude,
            )
          : null,
    };

    return ActivityModel(
      id: 'act-created',
      tripId: tripId,
      dayId: dayId,
      title: title,
      type: type,
      description: description,
      time: time,
      locationName: locationName,
      latitude: latitude,
      longitude: longitude,
      mapsUrl: lastCreate!['mapsUrl'] as String?,
      isCompleted: false,
      orderIndex: 0,
      createdBy: createdBy,
      createdAt: DateTime.utc(2026, 6, 1),
      flightNumber: flightNumber,
      trainNumber: trainNumber,
      transportCompany: transportCompany,
      bookingReference: bookingReference,
    );
  }

  @override
  Future<void> updateActivity({
    required String activityId,
    required String title,
    required ActivityType type,
    String? description,
    DateTime? time,
    String? locationName,
    double? latitude,
    double? longitude,
    String? flightNumber,
    String? trainNumber,
    String? transportCompany,
    String? bookingReference,
  }) async {
    lastUpdate = {
      'activityId': activityId,
      'title': title,
      'locationName': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'mapsUrl': MapsUrls.hasMapTarget(
        locationName: locationName,
        latitude: latitude,
        longitude: longitude,
      )
          ? MapsUrls.googleMapsSearch(
              query: locationName,
              latitude: latitude,
              longitude: longitude,
            )
          : null,
    };
  }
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
