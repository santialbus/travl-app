import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:travl/features/auth/domain/entities/user_entity.dart';
import 'package:travl/features/trip/data/models/member_model.dart';
import 'package:travl/features/trip/domain/entities/expense_entity.dart';
import 'package:travl/features/trip/domain/entities/settlement_entity.dart';
import 'package:travl/features/trip/domain/entities/trip_entity.dart';

UserEntity testUser({
  String id = 'user-1',
  String name = 'Ada',
  String? nickname = 'ada',
  String email = 'ada@travl.app',
  String preferredCurrency = 'EUR',
}) {
  return UserEntity(
    id: id,
    name: name,
    nickname: nickname,
    email: email,
    avatar: null,
    tripsOwned: const [],
    tripsJoined: const [],
    createdAt: DateTime.utc(2026, 1, 1),
    preferredCurrency: preferredCurrency,
  );
}

MemberEntity member({
  required String userId,
  required String role,
  DateTime? joinedAt,
}) {
  return MemberEntity(
    userId: userId,
    role: role,
    joinedAt: joinedAt ?? DateTime.utc(2026, 1, 1),
  );
}

TripEntity testTrip({
  String id = 'trip-1',
  String name = 'Lisbon',
  String destination = 'Portugal',
  String? countryCode,
  DateTime? startDate,
  DateTime? endDate,
  String ownerId = 'user-1',
  List<MemberEntity>? members,
  String inviteCode = 'TRVL-8K2M9Q',
}) {
  return TripEntity(
    id: id,
    name: name,
    destination: destination,
    countryCode: countryCode,
    startDate: startDate ?? DateTime.utc(2026, 6, 1),
    endDate: endDate ?? DateTime.utc(2026, 6, 5),
    ownerId: ownerId,
    members: members ??
        [
          member(userId: ownerId, role: 'host'),
          member(userId: 'user-2', role: 'cohost'),
          member(userId: 'user-3', role: 'member'),
        ],
    inviteCode: inviteCode,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

ExpenseEntity expense({
  String id = 'exp-1',
  String tripId = 'trip-1',
  String title = 'Dinner',
  double amount = 90,
  String currency = 'EUR',
  String paidBy = 'user-1',
  List<String> participants = const ['user-1', 'user-2', 'user-3'],
  ExpenseCategory category = ExpenseCategory.food,
  DateTime? createdAt,
  bool isSettlement = false,
  String? createdBy,
}) {
  return ExpenseEntity(
    id: id,
    tripId: tripId,
    title: title,
    amount: amount,
    currency: currency,
    paidBy: paidBy,
    participants: participants,
    category: category,
    createdAt: createdAt ?? DateTime.utc(2026, 6, 2, 20),
    isSettlement: isSettlement,
    createdBy: createdBy,
  );
}

SettlementEntity settlement({
  String id = 'set-1',
  String tripId = 'trip-1',
  String fromUserId = 'user-2',
  String toUserId = 'user-1',
  double amount = 30,
  String currency = 'EUR',
  bool isPaid = false,
  DateTime? paidAt,
}) {
  return SettlementEntity(
    id: id,
    tripId: tripId,
    fromUserId: fromUserId,
    toUserId: toUserId,
    amount: amount,
    currency: currency,
    isPaid: isPaid,
    paidAt: paidAt,
  );
}

Timestamp ts(DateTime date) => Timestamp.fromDate(date);

MemberModel memberModel({
  required String userId,
  required String role,
}) {
  return MemberModel(
    userId: userId,
    role: role,
    joinedAt: DateTime.utc(2026, 1, 1),
  );
}
