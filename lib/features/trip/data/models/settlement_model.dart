import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/settlement_entity.dart';

class SettlementModel extends SettlementEntity {
  const SettlementModel({
    required super.id,
    required super.tripId,
    required super.fromUserId,
    required super.toUserId,
    required super.amount,
    required super.currency,
    required super.isPaid,
    super.paidAt,
  });

  factory SettlementModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SettlementModel.fromMap(data, id: doc.id);
  }

  factory SettlementModel.fromMap(Map<String, dynamic> data, {String? id}) {
    return SettlementModel(
      id: id ?? data['id'] as String,
      tripId: data['tripId'] as String,
      fromUserId: data['fromUserId'] as String,
      toUserId: data['toUserId'] as String,
      amount: (data['amount'] as num).toDouble(),
      currency: data['currency'] as String,
      isPaid: data['isPaid'] as bool? ?? false,
      paidAt: _asDateTime(data['paidAt']),
    );
  }

  Map<String, dynamic> toFirestore() => toMap();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tripId': tripId,
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'amount': amount,
      'currency': currency,
      'isPaid': isPaid,
      'paidAt': paidAt != null ? Timestamp.fromDate(paidAt!) : null,
    };
  }
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
