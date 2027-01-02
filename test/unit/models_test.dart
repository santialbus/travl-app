import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/constants/firebase_constants.dart';
import 'package:travl/features/auth/data/models/user_model.dart';
import 'package:travl/features/auth/domain/entities/user_avatar.dart';
import 'package:travl/features/trip/data/models/activity_model.dart';
import 'package:travl/features/trip/data/models/checklist_item_model.dart';
import 'package:travl/features/trip/data/models/day_model.dart';
import 'package:travl/features/trip/data/models/expense_model.dart';
import 'package:travl/features/trip/data/models/member_model.dart';
import 'package:travl/features/trip/data/models/settlement_model.dart';
import 'package:travl/features/trip/data/models/trip_model.dart';
import 'package:travl/features/trip/domain/entities/activity_entity.dart';
import 'package:travl/features/trip/domain/entities/checklist_item_entity.dart';
import 'package:travl/features/trip/domain/entities/expense_entity.dart';

import '../helpers/fixtures.dart';

void main() {
  final createdAt = DateTime.utc(2026, 6, 2, 10);

  group('MemberModel', () {
    test('round-trips through toMap/fromMap', () {
      final model = memberModel(userId: 'u1', role: 'host');
      final parsed = MemberModel.fromMap(model.toMap());

      expect(parsed.userId, 'u1');
      expect(parsed.role, 'host');
      expect(parsed.joinedAt.toUtc(), DateTime.utc(2026, 1, 1));
    });

    test('defaults a missing role to member', () {
      final parsed = MemberModel.fromMap({
        'userId': 'u2',
        'joinedAt': ts(createdAt),
      });

      expect(parsed.role, 'member');
      expect(parsed.isMember, isTrue);
    });
  });

  group('TripModel', () {
    test('parses timestamps, members and optional cover image', () {
      final trip = TripModel.fromMap({
        FirebaseConstants.tripNameField: 'Lisbon',
        FirebaseConstants.tripDestinationField: 'Portugal',
        FirebaseConstants.tripStartDateField: ts(DateTime.utc(2026, 6, 1)),
        FirebaseConstants.tripEndDateField: ts(DateTime.utc(2026, 6, 5)),
        FirebaseConstants.tripOwnerIdField: 'user-1',
        FirebaseConstants.tripMembersField: [
          memberModel(userId: 'user-1', role: 'host').toMap(),
        ],
        FirebaseConstants.tripInviteCodeField: 'TRVL-8K2M9Q',
        FirebaseConstants.tripCoverImageField: null,
        FirebaseConstants.tripCreatedAtField: ts(createdAt),
      }, id: 'trip-1');

      expect(trip.id, 'trip-1');
      expect(trip.coverImage, isNull);
      expect(trip.members, hasLength(1));
      expect(trip.numberOfDays, 5);
      expect(trip.countryCode, isNull);
    });

    test('parses an optional countryCode', () {
      final trip = TripModel.fromMap({
        FirebaseConstants.tripNameField: 'Lisbon',
        FirebaseConstants.tripDestinationField: 'Lisbon, Portugal',
        FirebaseConstants.tripCountryCodeField: 'PT',
        FirebaseConstants.tripStartDateField: ts(DateTime.utc(2026, 6, 1)),
        FirebaseConstants.tripEndDateField: ts(DateTime.utc(2026, 6, 5)),
        FirebaseConstants.tripOwnerIdField: 'user-1',
        FirebaseConstants.tripMembersField: [
          memberModel(userId: 'user-1', role: 'host').toMap(),
        ],
        FirebaseConstants.tripInviteCodeField: 'TRVL-8K2M9Q',
        FirebaseConstants.tripCoverImageField: null,
        FirebaseConstants.tripCreatedAtField: ts(createdAt),
      }, id: 'trip-1');

      expect(trip.countryCode, 'PT');
      expect(trip.toMap()[FirebaseConstants.tripCountryCodeField], 'PT');
    });

    test('toMap writes timestamps and member maps', () {
      final trip = TripModel(
        id: 'trip-1',
        name: 'Lisbon',
        destination: 'Portugal',
        startDate: DateTime.utc(2026, 6, 1),
        endDate: DateTime.utc(2026, 6, 5),
        ownerId: 'user-1',
        members: [memberModel(userId: 'user-1', role: 'host')],
        inviteCode: 'TRVL-8K2M9Q',
        createdAt: createdAt,
      );

      final map = trip.toMap();
      expect(map[FirebaseConstants.tripStartDateField], isA<Timestamp>());
      expect(map[FirebaseConstants.tripMembersField], isA<List>());
      expect(map[FirebaseConstants.tripCohostIdsField], isEmpty);
    });

    test('toMap writes cohostIds from members with the cohost role', () {
      final trip = TripModel(
        id: 'trip-1',
        name: 'Lisbon',
        destination: 'Portugal',
        startDate: DateTime.utc(2026, 6, 1),
        endDate: DateTime.utc(2026, 6, 5),
        ownerId: 'user-1',
        members: [
          memberModel(userId: 'user-1', role: 'host'),
          memberModel(userId: 'user-2', role: 'cohost'),
        ],
        inviteCode: 'TRVL-8K2M9Q',
        createdAt: createdAt,
      );

      expect(trip.toMap()[FirebaseConstants.tripCohostIdsField], ['user-2']);
    });

    test('copyWith updates selected fields', () {
      final trip = TripModel(
        id: 'trip-1',
        name: 'Lisbon',
        destination: 'Portugal',
        startDate: DateTime.utc(2026, 6, 1),
        endDate: DateTime.utc(2026, 6, 5),
        ownerId: 'user-1',
        members: [memberModel(userId: 'user-1', role: 'host')],
        inviteCode: 'TRVL-8K2M9Q',
        createdAt: createdAt,
      );

      final updated = trip.copyWith(name: 'Porto', destination: 'Porto');
      expect(updated.name, 'Porto');
      expect(updated.destination, 'Porto');
      expect(updated.id, 'trip-1');
    });
  });

  group('ActivityModel', () {
    Map<String, dynamic> baseMap({
      dynamic latitude,
      dynamic longitude,
      dynamic time,
    }) {
      return {
        'tripId': 'trip-1',
        'dayId': 'day-1',
        'title': 'Belem Tower',
        'type': 'place',
        'description': null,
        'time': time,
        'locationName': 'Belem',
        'latitude': latitude,
        'longitude': longitude,
        'mapsUrl': null,
        'isCompleted': null,
        'orderIndex': 1,
        'createdBy': 'user-1',
        'createdAt': ts(createdAt),
      };
    }

    test('parses integer coordinates as doubles', () {
      final activity = ActivityModel.fromMap(
        baseMap(latitude: 38, longitude: -9),
        id: 'act-1',
      );

      expect(activity.latitude, 38.0);
      expect(activity.longitude, -9.0);
      expect(activity.isCompleted, isFalse);
    });

    test('parses double coordinates and optional timestamps', () {
      final activity = ActivityModel.fromMap(
        baseMap(
          latitude: 38.6916,
          longitude: -9.2160,
          time: ts(DateTime.utc(2026, 6, 2, 9)),
        ),
        id: 'act-1',
      );

      expect(activity.latitude, closeTo(38.6916, 0.00001));
      expect(activity.time, isNotNull);
    });

    test('keeps null coordinates and unknown types as note', () {
      final activity = ActivityModel.fromMap(
        {
          ...baseMap(),
          'type': 'unknown-type',
        },
        id: 'act-1',
      );

      expect(activity.latitude, isNull);
      expect(activity.longitude, isNull);
      expect(activity.type, ActivityType.note);
    });

    test('copyWith updates title and completion', () {
      final activity = ActivityModel.fromMap(baseMap(), id: 'act-1');
      final updated = activity.copyWith(title: 'Jerónimos', isCompleted: true);

      expect(updated.title, 'Jerónimos');
      expect(updated.isCompleted, isTrue);
      expect(updated.id, 'act-1');
    });

    test('round-trips through toMap', () {
      final activity = ActivityModel.fromMap(
        baseMap(latitude: 1, longitude: 2),
        id: 'act-1',
      );
      final parsed = ActivityModel.fromMap(activity.toMap());

      expect(parsed.id, 'act-1');
      expect(parsed.latitude, 1.0);
    });
  });

  group('ExpenseModel', () {
    test('parses integer amounts and missing optional fields', () {
      final expense = ExpenseModel.fromMap({
        'tripId': 'trip-1',
        'title': 'Taxi',
        'amount': 18,
        'currency': 'EUR',
        'paidBy': 'user-1',
        'participants': ['user-1', 'user-2'],
        'category': 'transport',
        'createdAt': ts(createdAt),
      }, id: 'exp-1');

      expect(expense.amount, 18.0);
      expect(expense.isSettlement, isFalse);
      expect(expense.createdBy, isNull);
      expect(expense.category, ExpenseCategory.transport);
    });

    test('falls back to other for unknown categories', () {
      final expense = ExpenseModel.fromMap({
        'tripId': 'trip-1',
        'title': 'Misc',
        'amount': 3.5,
        'currency': 'USD',
        'paidBy': 'user-1',
        'participants': null,
        'category': 'not-a-category',
        'createdAt': createdAt,
        'isSettlement': true,
        'createdBy': 'user-1',
      }, id: 'exp-2');

      expect(expense.participants, isEmpty);
      expect(expense.category, ExpenseCategory.other);
      expect(expense.isSettlement, isTrue);
    });
  });

  group('ChecklistItemModel', () {
    test('defaults isDone and unknown types', () {
      final item = ChecklistItemModel.fromMap({
        'tripId': 'trip-1',
        'title': 'Passport',
        'type': 'mystery',
        'createdAt': ts(createdAt),
      }, id: 'chk-1');

      expect(item.isDone, isFalse);
      expect(item.type, ChecklistType.preTip);
      expect(item.assignedTo, isNull);
    });

    test('copyWith toggles completion', () {
      final item = ChecklistItemModel.fromMap({
        'tripId': 'trip-1',
        'title': 'Passport',
        'isDone': false,
        'type': 'during',
        'createdAt': ts(createdAt),
        'assignedTo': 'user-2',
      }, id: 'chk-1');

      final updated = item.copyWith(isDone: true);
      expect(updated.isDone, isTrue);
      expect(updated.assignedTo, 'user-2');
    });
  });

  group('SettlementModel', () {
    test('parses integer amounts and null paidAt', () {
      final settlement = SettlementModel.fromMap({
        'tripId': 'trip-1',
        'fromUserId': 'user-2',
        'toUserId': 'user-1',
        'amount': 30,
        'currency': 'EUR',
      }, id: 'set-1');

      expect(settlement.amount, 30.0);
      expect(settlement.isPaid, isFalse);
      expect(settlement.paidAt, isNull);
    });

    test('parses paid settlements with timestamps', () {
      final settlement = SettlementModel.fromMap({
        'tripId': 'trip-1',
        'fromUserId': 'user-2',
        'toUserId': 'user-1',
        'amount': 12.5,
        'currency': 'EUR',
        'isPaid': true,
        'paidAt': ts(createdAt),
      }, id: 'set-1');

      expect(settlement.isPaid, isTrue);
      expect(settlement.paidAt, isNotNull);
    });
  });

  group('DayModel', () {
    test('round-trips a trip day', () {
      final day = DayModel.fromMap({
        'tripId': 'trip-1',
        'date': ts(DateTime.utc(2026, 6, 1)),
        'title': 'Day 1',
        'dayNumber': 1,
      }, id: 'day-1');

      expect(day.dayNumber, 1);
      expect(DayModel.fromMap(day.toMap()).id, 'day-1');
    });
  });

  group('UserModel', () {
    test('fills defaults for missing optional fields', () {
      final user = UserModel.fromMap({
        FirebaseConstants.userCreatedAtField: ts(createdAt),
      }, id: 'user-1');

      expect(user.name, '');
      expect(user.email, '');
      expect(user.nickname, isNull);
      expect(user.preferredCurrency, 'EUR');
      expect(user.tripsOwned, isEmpty);
      expect(user.avatar, isNull);
    });

    test('does not throw when createdAt is missing on a stub profile', () {
      final user = UserModel.fromMap({
        FirebaseConstants.userNicknameField: 'ada',
      }, id: 'user-1');

      expect(user.nickname, 'ada');
      expect(user.createdAt, isNotNull);
    });

    test('parses avatar maps and unknown styles', () {
      final user = UserModel.fromMap({
        FirebaseConstants.userNameField: 'Ada',
        FirebaseConstants.userEmailField: 'ada@travl.app',
        FirebaseConstants.userAvatarField: {
          'style': 'unknown',
          'seed': 'seed-1',
        },
        FirebaseConstants.userTripsOwnedField: ['trip-1'],
        FirebaseConstants.userCreatedAtField: ts(createdAt),
        FirebaseConstants.userPreferredCurrencyField: 'USD',
      }, id: 'user-1');

      expect(user.avatar!.style, UserAvatarStyle.avataaars);
      expect(user.avatar!.backgroundColor, 'b6e3f4');
      expect(user.preferredCurrency, 'USD');
    });

    test('copyWith and toMap keep avatar data', () {
      final user = UserModel.fromFirebaseUser(
        uid: 'user-1',
        name: 'Ada',
        email: 'ada@travl.app',
      ).copyWith(
        avatar: const UserAvatar(seed: 'abc'),
        preferredCurrency: 'GBP',
      );

      final map = user.toMap();
      expect(map[FirebaseConstants.userPreferredCurrencyField], 'GBP');
      expect(map[FirebaseConstants.userAvatarField]['seed'], 'abc');
    });
  });
}
