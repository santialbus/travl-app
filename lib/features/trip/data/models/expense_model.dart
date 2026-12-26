import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/expense_entity.dart';

class ExpenseModel extends ExpenseEntity {
  const ExpenseModel({
    required super.id,
    required super.tripId,
    required super.title,
    required super.amount,
    required super.currency,
    required super.paidBy,
    required super.participants,
    required super.category,
    required super.createdAt,
    required super.isSettlement,
    super.createdBy,
  });

  factory ExpenseModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ExpenseModel.fromMap(data, id: doc.id);
  }

  factory ExpenseModel.fromMap(Map<String, dynamic> data, {String? id}) {
    return ExpenseModel(
      id: id ?? data['id'] as String,
      tripId: data['tripId'] as String,
      title: data['title'] as String,
      amount: (data['amount'] as num).toDouble(),
      currency: data['currency'] as String,
      paidBy: data['paidBy'] as String,
      participants: List<String>.from(data['participants'] ?? []),
      category: ExpenseCategory.fromString(data['category'] as String),
      createdAt: _asDateTime(data['createdAt'])!,
      isSettlement: data['isSettlement'] as bool? ?? false,
      createdBy: data['createdBy'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => toMap();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tripId': tripId,
      'title': title,
      'amount': amount,
      'currency': currency,
      'paidBy': paidBy,
      'participants': participants,
      'category': category.value,
      'createdAt': Timestamp.fromDate(createdAt),
      'isSettlement': isSettlement,
      'createdBy': createdBy,
    };
  }
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
