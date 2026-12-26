import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/day_entity.dart';

class DayModel extends DayEntity {
  const DayModel({
    required super.id,
    required super.tripId,
    required super.date,
    required super.title,
    required super.dayNumber,
  });

  factory DayModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DayModel.fromMap(data, id: doc.id);
  }

  factory DayModel.fromMap(Map<String, dynamic> data, {String? id}) {
    return DayModel(
      id: id ?? data['id'] as String,
      tripId: data['tripId'] as String,
      date: _asDateTime(data['date'])!,
      title: data['title'] as String,
      dayNumber: data['dayNumber'] as int,
    );
  }

  Map<String, dynamic> toFirestore() => toMap();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tripId': tripId,
      'date': Timestamp.fromDate(date),
      'title': title,
      'dayNumber': dayNumber,
    };
  }
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}