import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/activity_entity.dart';

class ActivityModel extends ActivityEntity {
  const ActivityModel({
    required super.id,
    required super.tripId,
    required super.dayId,
    required super.title,
    required super.type,
    super.description,
    super.time,
    super.locationName,
    super.latitude,
    super.longitude,
    super.mapsUrl,
    required super.isCompleted,
    required super.orderIndex,
    required super.createdBy,
    required super.createdAt,
    super.flightNumber,
    super.trainNumber,
    super.transportCompany,
    super.bookingReference,
  });

  factory ActivityModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ActivityModel.fromMap(data, id: doc.id);
  }

  factory ActivityModel.fromMap(Map<String, dynamic> data, {String? id}) {
    return ActivityModel(
      id: id ?? data['id'] as String,
      tripId: data['tripId'] as String,
      dayId: data['dayId'] as String,
      title: data['title'] as String,
      type: ActivityType.fromString(data['type'] as String),
      description: data['description'] as String?,
      time: _asDateTime(data['time']),
      locationName: data['locationName'] as String?,
      latitude: _asDouble(data['latitude']),
      longitude: _asDouble(data['longitude']),
      mapsUrl: data['mapsUrl'] as String?,
      isCompleted: data['isCompleted'] as bool? ?? false,
      orderIndex: data['orderIndex'] as int,
      createdBy: data['createdBy'] as String,
      createdAt: _asDateTime(data['createdAt'])!,
      flightNumber: data['flightNumber'] as String?,
      trainNumber: data['trainNumber'] as String?,
      transportCompany: data['transportCompany'] as String?,
      bookingReference: data['bookingReference'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => toMap();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tripId': tripId,
      'dayId': dayId,
      'title': title,
      'type': type.value,
      'description': description,
      'time': time != null ? Timestamp.fromDate(time!) : null,
      'locationName': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'mapsUrl': mapsUrl,
      'isCompleted': isCompleted,
      'orderIndex': orderIndex,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'flightNumber': flightNumber,
      'trainNumber': trainNumber,
      'transportCompany': transportCompany,
      'bookingReference': bookingReference,
    };
  }

  ActivityModel copyWith({
    String? id,
    String? tripId,
    String? dayId,
    String? title,
    ActivityType? type,
    String? description,
    DateTime? time,
    String? locationName,
    double? latitude,
    double? longitude,
    String? mapsUrl,
    bool? isCompleted,
    int? orderIndex,
    String? createdBy,
    DateTime? createdAt,
    String? flightNumber,
    String? trainNumber,
    String? transportCompany,
    String? bookingReference,
  }) {
    return ActivityModel(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      dayId: dayId ?? this.dayId,
      title: title ?? this.title,
      type: type ?? this.type,
      description: description ?? this.description,
      time: time ?? this.time,
      locationName: locationName ?? this.locationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      mapsUrl: mapsUrl ?? this.mapsUrl,
      isCompleted: isCompleted ?? this.isCompleted,
      orderIndex: orderIndex ?? this.orderIndex,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      flightNumber: flightNumber ?? this.flightNumber,
      trainNumber: trainNumber ?? this.trainNumber,
      transportCompany: transportCompany ?? this.transportCompany,
      bookingReference: bookingReference ?? this.bookingReference,
    );
  }
}

double? _asDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return null;
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
