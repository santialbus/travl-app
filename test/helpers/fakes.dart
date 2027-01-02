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
import 'package:travl/features/notifications/data/datasources/notification_remote_datasource.dart';
import 'package:travl/features/trip/domain/entities/checklist_item_entity.dart';
import 'package:travl/features/trip/domain/repositories/checklist_repository.dart';
import 'package:travl/features/trip/domain/repositories/trip_repository.dart';
import 'package:travl/features/share/domain/share_repository.dart';
import 'package:travl/features/share/domain/shared_itinerary.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'fixtures.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.currentUser,
    Set<String>? takenNicknames,
  }) : takenNicknames = takenNicknames ?? <String>{};

  UserEntity? currentUser;
  String? nextErrorCode;
  int signInCalls = 0;
  int signUpCalls = 0;
  int nicknameUpdateCalls = 0;
  String? lastSignInIdentifier;
  String? lastSignUpNickname;
  String? lastUpdatedNickname;
  final Set<String> takenNicknames;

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
    lastSignInIdentifier = email;
    if (nextErrorCode != null) {
      throw Exception(nextErrorCode);
    }
    currentUser = testUser(email: email.contains('@') ? email : '$email@travl.app');
    _controller.add(currentUser);
    return currentUser!;
  }

  @override
  Future<UserEntity> signUpWithEmailPassword({
    required String email,
    required String password,
    required String name,
    required String nickname,
  }) async {
    signUpCalls++;
    lastSignUpNickname = nickname;
    if (nextErrorCode != null) {
      throw Exception(nextErrorCode);
    }
    currentUser = testUser(email: email, name: name, nickname: nickname);
    _controller.add(currentUser);
    return currentUser!;
  }

  @override
  Future<bool> isNicknameAvailable(String nick, {String? currentUid}) async {
    final normalized = nick.trim().toLowerCase();
    if (currentUser?.nickname == normalized) return true;
    return !takenNicknames.contains(normalized);
  }

  @override
  Future<UserEntity> updateNickname(String nickname) async {
    nicknameUpdateCalls++;
    lastUpdatedNickname = nickname;
    final user = currentUser ?? testUser();
    currentUser = UserEntity(
      id: user.id,
      name: user.name,
      nickname: nickname,
      email: user.email,
      photoUrl: user.photoUrl,
      avatar: user.avatar,
      tripsOwned: user.tripsOwned,
      tripsJoined: user.tripsJoined,
      createdAt: user.createdAt,
      preferredCurrency: user.preferredCurrency,
    );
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

  int deleteCalls = 0;
  String? lastDeletedId;

  @override
  Future<void> deleteActivity(String activityId) async {
    deleteCalls++;
    lastDeletedId = activityId;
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
  FakeTripRepository({TripEntity? trip, List<TripEntity>? trips})
      : trip = trip ?? (trips != null && trips.isNotEmpty ? trips.first : testTrip()),
        trips = trips;

  TripEntity trip;
  List<TripEntity>? trips;
  String? joinError;
  Object? deleteError;
  Object? leaveError;
  Completer<void>? deleteCompleter;
  Completer<void>? leaveCompleter;
  int createCalls = 0;
  int joinCalls = 0;
  int deleteCalls = 0;
  int leaveCalls = 0;
  String? lastJoinCode;
  String? lastDeletedTripId;

  @override
  Future<TripEntity> createTrip({
    required String name,
    required String destination,
    String? countryCode,
    required DateTime startDate,
    required DateTime endDate,
    required String ownerId,
  }) async {
    createCalls++;
    trip = testTrip(
      name: name,
      destination: destination,
      countryCode: countryCode,
      startDate: startDate,
      endDate: endDate,
      ownerId: ownerId,
    );
    return trip;
  }

  @override
  Stream<List<TripEntity>> getUserTrips(String userId) async* {
    yield trips ?? [trip];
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
    String? countryCode,
    required DateTime startDate,
    required DateTime endDate,
  }) async {}

  @override
  Future<void> setTripCountryCode({
    required String tripId,
    required String countryCode,
  }) async {}

  @override
  Future<void> deleteTrip(String tripId) async {
    deleteCalls++;
    lastDeletedTripId = tripId;
    final gate = deleteCompleter;
    if (gate != null) {
      await gate.future;
    }
    if (deleteError != null) {
      throw deleteError!;
    }
  }

  @override
  Future<void> leaveTrip(String tripId, String userId) async {
    leaveCalls++;
    final gate = leaveCompleter;
    if (gate != null) {
      await gate.future;
    }
    if (leaveError != null) {
      throw leaveError!;
    }
  }

  @override
  Future<void> updateMemberRole({
    required String tripId,
    required String userId,
    required String newRole,
  }) async {}
}

class FakeChecklistRepository implements ChecklistRepository {
  FakeChecklistRepository({List<ChecklistItemEntity>? items})
      : items = List<ChecklistItemEntity>.of(items ?? const []);

  final List<ChecklistItemEntity> items;
  final _controller = StreamController<List<ChecklistItemEntity>>.broadcast();
  int deleteCalls = 0;
  String? lastDeletedId;

  void _emit() => _controller.add(List<ChecklistItemEntity>.of(items));

  @override
  Stream<List<ChecklistItemEntity>> getTripChecklist(String tripId) async* {
    yield List<ChecklistItemEntity>.of(items);
    yield* _controller.stream;
  }

  @override
  Future<ChecklistItemEntity> createItem({
    required String tripId,
    required String title,
    required ChecklistType type,
    String? assignedTo,
  }) async {
    final item = ChecklistItemEntity(
      id: 'item-${items.length + 1}',
      tripId: tripId,
      title: title,
      isDone: false,
      type: type,
      createdAt: DateTime.utc(2026, 6, 1),
      assignedTo: assignedTo,
    );
    items.add(item);
    _emit();
    return item;
  }

  @override
  Future<void> updateItem({
    required String itemId,
    required String title,
    required ChecklistType type,
    String? assignedTo,
  }) async {}

  @override
  Future<void> toggleItem(String itemId, bool isDone) async {}

  @override
  Future<void> deleteItem(String itemId) async {
    deleteCalls++;
    lastDeletedId = itemId;
    items.removeWhere((item) => item.id == itemId);
    _emit();
  }

  Future<void> dispose() => _controller.close();
}

class FakeShareRepository implements ShareRepository {
  FakeShareRepository({
    this.publicItinerary,
    this.preview,
    this.ownShare = false,
    List<SavedItinerary>? saved,
  }) : saved = List<SavedItinerary>.of(saved ?? const []);

  SharedItinerary? publicItinerary;
  SharedItinerary? preview;
  bool ownShare;
  bool savedFlag = false;
  List<SavedItinerary> saved;
  String publishedShareId = 'abcdefghijklmnopqrstuv';
  int publishCalls = 0;

  @override
  Future<SharedItinerary?> getPublicItinerary(String shareId) async {
    return publicItinerary;
  }

  @override
  Future<Map<String, dynamic>> buildSanitizedCopy(String tripId) async {
    final itinerary = preview ?? publicItinerary;
    if (itinerary == null) {
      return {
        'name': 'Lisbon',
        'destination': 'Portugal',
        'startDate': DateTime.utc(2026, 6, 1).toIso8601String(),
        'endDate': DateTime.utc(2026, 6, 5).toIso8601String(),
        'days': const [],
        'updatedAt': DateTime.utc(2026, 6, 1).toIso8601String(),
      };
    }
    return {
      'name': itinerary.name,
      'destination': itinerary.destination,
      'startDate': itinerary.startDate.toIso8601String(),
      'endDate': itinerary.endDate.toIso8601String(),
      'days': [
        for (final day in itinerary.days)
          {
            'date': day.date.toIso8601String(),
            'title': day.title,
            'dayNumber': day.dayNumber,
            'activities': [
              for (final activity in day.activities)
                {
                  'type': activity.type,
                  'title': activity.title,
                  if (activity.time != null)
                    'time': activity.time!.toIso8601String(),
                  if (activity.description != null)
                    'description': activity.description,
                  if (activity.locationName != null)
                    'locationName': activity.locationName,
                },
            ],
          },
      ],
      'updatedAt': DateTime.utc(2026, 6, 1).toIso8601String(),
    };
  }

  @override
  Future<String> publish(String tripId) async {
    publishCalls++;
    return publishedShareId;
  }

  @override
  Future<void> update(String tripId) async {}

  @override
  Future<void> disable(String tripId) async {}

  @override
  Future<void> deleteShareArtifacts(String shareId) async {}

  @override
  Future<bool> isOwnShare(String shareId) async => ownShare;

  @override
  Future<void> saveItinerary({
    required String shareId,
    required SharedItinerary itinerary,
  }) async {
    savedFlag = true;
  }

  @override
  Future<void> removeSavedItinerary(String shareId) async {
    saved.removeWhere((item) => item.shareId == shareId);
    savedFlag = false;
  }

  @override
  Future<bool> isSaved(String shareId) async => savedFlag;

  @override
  Stream<List<SavedItinerary>> watchSavedItineraries(String uid) async* {
    yield List<SavedItinerary>.of(saved);
  }
}

class FakeNotificationRemoteDataSource extends NotificationRemoteDataSource {
  @override
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getExpensesSince(
    String tripId,
    DateTime since,
    DateTime until,
  ) async =>
      const [];

  @override
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getActivitiesSince(
    String tripId,
    DateTime since,
    DateTime until,
  ) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> getMembersSince(
    String tripId,
    DateTime since,
    DateTime until,
  ) async =>
      const [];

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchNewExpenses(
    String tripId, {
    DateTime? after,
  }) =>
      const Stream.empty();

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchNewActivities(
    String tripId, {
    DateTime? after,
  }) =>
      const Stream.empty();

  @override
  Stream<List<Map<String, dynamic>>> watchNewMembers(
    String tripId, {
    DateTime? after,
  }) =>
      const Stream.empty();
}
