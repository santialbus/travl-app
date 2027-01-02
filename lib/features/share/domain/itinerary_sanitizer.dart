import 'package:cloud_firestore/cloud_firestore.dart';

/// Builds the public itinerary copy from an explicit allowlist.
///
/// Never copies documents via `toFirestore()` / `toMap()`. Forbidden fields
/// (booking codes, member data, ids, expenses, …) are omitted even if present
/// on the source maps.
class ItinerarySanitizer {
  ItinerarySanitizer._();

  static const rootKeys = {
    'name',
    'destination',
    'startDate',
    'endDate',
    'days',
    'updatedAt',
  };

  static const dayKeys = {
    'date',
    'title',
    'dayNumber',
    'activities',
  };

  static const fullActivityKeys = {
    'type',
    'title',
    'time',
    'description',
    'locationName',
    'latitude',
    'longitude',
    'orderIndex',
  };

  static const transportActivityKeys = {
    'type',
    'title',
    'time',
  };

  static const forbiddenKeys = {
    'bookingReference',
    'flightNumber',
    'trainNumber',
    'transportCompany',
    'createdBy',
    'createdAt',
    'expenses',
    'settlements',
    'checklist',
    'members',
    'memberIds',
    'emails',
    'email',
    'files',
    'inviteCode',
    'tripId',
    'ownerId',
    'id',
    'activityId',
    'dayId',
    'isCompleted',
    'countryCode',
    'coverImage',
    'mapsUrl',
    'shareId',
    'cohostIds',
    'joinCode',
  };

  static const _transportTypes = {'flight', 'transport'};

  /// Returns a JSON-safe map (ISO-8601 dates) suitable for tests and encoding.
  static Map<String, dynamic> buildPublicCopy({
    required Map<String, dynamic> trip,
    required List<Map<String, dynamic>> days,
    required List<Map<String, dynamic>> activities,
    DateTime? updatedAt,
  }) {
    final sortedDays = [...days]..sort((a, b) {
        final aNum = _asInt(a['dayNumber']) ?? 0;
        final bNum = _asInt(b['dayNumber']) ?? 0;
        return aNum.compareTo(bNum);
      });

    final publicDays = <Map<String, dynamic>>[];
    for (final day in sortedDays) {
      final dayId = day['id'] as String?;
      final dayActivities = activities.where((activity) {
        if (dayId == null) return false;
        return activity['dayId'] == dayId;
      }).toList()
        ..sort((a, b) {
          final aOrder = _asInt(a['orderIndex']) ?? 0;
          final bOrder = _asInt(b['orderIndex']) ?? 0;
          return aOrder.compareTo(bOrder);
        });

      publicDays.add({
        'date': _jsonDate(day['date']),
        'title': _asString(day['title']) ?? '',
        'dayNumber': _asInt(day['dayNumber']) ?? 0,
        'activities': [
          for (final activity in dayActivities)
            if (_sanitizeActivity(activity) case final sanitized?) sanitized,
        ],
      });
    }

    return {
      'name': _asString(trip['name']) ?? '',
      'destination': _asString(trip['destination']) ?? '',
      'startDate': _jsonDate(trip['startDate']),
      'endDate': _jsonDate(trip['endDate']),
      'days': publicDays,
      'updatedAt': (updatedAt ?? DateTime.now().toUtc()).toIso8601String(),
    };
  }

  /// Converts a JSON-safe sanitizer map into Firestore field types.
  static Map<String, dynamic> toFirestorePayload(Map<String, dynamic> copy) {
    return {
      'name': copy['name'],
      'destination': copy['destination'],
      'startDate': _toTimestamp(copy['startDate']),
      'endDate': _toTimestamp(copy['endDate']),
      'updatedAt': _toTimestamp(copy['updatedAt']) ?? Timestamp.now(),
      'days': [
        for (final day in (copy['days'] as List? ?? const []))
          _dayToFirestore(Map<String, dynamic>.from(day as Map)),
      ],
    };
  }

  static Map<String, dynamic>? _sanitizeActivity(Map<String, dynamic> activity) {
    final type = _asString(activity['type']) ?? 'note';
    if (type == 'expense') return null;

    final title = _asString(activity['title']) ?? '';
    final time = _jsonDate(activity['time']);

    if (_transportTypes.contains(type)) {
      return {
        'type': type,
        'title': title,
        if (time != null) 'time': time,
      };
    }

    final description = _asString(activity['description']);
    final locationName = _asString(activity['locationName']);
    final latitude = _asDouble(activity['latitude']);
    final longitude = _asDouble(activity['longitude']);
    final orderIndex = _asInt(activity['orderIndex']);

    return {
      'type': type,
      'title': title,
      if (time != null) 'time': time,
      if (description != null && description.isNotEmpty)
        'description': description,
      if (locationName != null && locationName.isNotEmpty)
        'locationName': locationName,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (orderIndex != null) 'orderIndex': orderIndex,
    };
  }

  static Map<String, dynamic> _dayToFirestore(Map<String, dynamic> day) {
    return {
      'date': _toTimestamp(day['date']),
      'title': day['title'],
      'dayNumber': day['dayNumber'],
      'activities': [
        for (final activity in (day['activities'] as List? ?? const []))
          _activityToFirestore(Map<String, dynamic>.from(activity as Map)),
      ],
    };
  }

  static Map<String, dynamic> _activityToFirestore(
    Map<String, dynamic> activity,
  ) {
    final type = activity['type'] as String? ?? 'note';
    if (_transportTypes.contains(type)) {
      return {
        'type': type,
        'title': activity['title'],
        if (activity['time'] != null) 'time': _toTimestamp(activity['time']),
      };
    }

    return {
      'type': type,
      'title': activity['title'],
      if (activity['time'] != null) 'time': _toTimestamp(activity['time']),
      if (activity['description'] != null) 'description': activity['description'],
      if (activity['locationName'] != null)
        'locationName': activity['locationName'],
      if (activity['latitude'] != null) 'latitude': activity['latitude'],
      if (activity['longitude'] != null) 'longitude': activity['longitude'],
      if (activity['orderIndex'] != null) 'orderIndex': activity['orderIndex'],
    };
  }

  static String? _jsonDate(dynamic value) {
    final date = asDateTime(value);
    return date?.toUtc().toIso8601String();
  }

  static Timestamp? _toTimestamp(dynamic value) {
    final date = asDateTime(value);
    if (date == null) return null;
    return Timestamp.fromDate(date);
  }

  static DateTime? asDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static String? _asString(dynamic value) {
    if (value is String) return value;
    return null;
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  static double? _asDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return null;
  }
}
