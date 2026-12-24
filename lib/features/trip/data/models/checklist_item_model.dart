import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/checklist_item_entity.dart';

class ChecklistItemModel extends ChecklistItemEntity {
  const ChecklistItemModel({
    required super.id,
    required super.tripId,
    required super.title,
    required super.isDone,
    required super.type,
    required super.createdAt,
    super.assignedTo,
  });

  factory ChecklistItemModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChecklistItemModel.fromMap(data, id: doc.id);
  }

  factory ChecklistItemModel.fromMap(Map<String, dynamic> data, {String? id}) {
    return ChecklistItemModel(
      id: id ?? data['id'] as String,
      tripId: data['tripId'] as String,
      title: data['title'] as String,
      isDone: data['isDone'] as bool? ?? false,
      type: ChecklistType.fromString(data['type'] as String),
      createdAt: _asDateTime(data['createdAt'])!,
      assignedTo: data['assignedTo'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => toMap();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tripId': tripId,
      'title': title,
      'isDone': isDone,
      'type': type.value,
      'createdAt': Timestamp.fromDate(createdAt),
      'assignedTo': assignedTo,
    };
  }

  ChecklistItemModel copyWith({
    String? id,
    String? tripId,
    String? title,
    bool? isDone,
    ChecklistType? type,
    DateTime? createdAt,
    String? assignedTo,
  }) {
    return ChecklistItemModel(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      assignedTo: assignedTo ?? this.assignedTo,
    );
  }
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
