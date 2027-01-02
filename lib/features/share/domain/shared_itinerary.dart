import 'itinerary_sanitizer.dart';

class SharedItinerary {
  final String name;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final List<SharedDay> days;
  final DateTime? updatedAt;

  const SharedItinerary({
    required this.name,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.days,
    this.updatedAt,
  });

  factory SharedItinerary.fromMap(Map<String, dynamic> data) {
    final days = (data['days'] as List? ?? const [])
        .map((day) => SharedDay.fromMap(Map<String, dynamic>.from(day as Map)))
        .toList()
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));

    return SharedItinerary(
      name: data['name'] as String? ?? '',
      destination: data['destination'] as String? ?? '',
      startDate: ItinerarySanitizer.asDateTime(data['startDate']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      endDate: ItinerarySanitizer.asDateTime(data['endDate']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      days: days,
      updatedAt: ItinerarySanitizer.asDateTime(data['updatedAt']),
    );
  }
}

class SharedDay {
  final DateTime date;
  final String title;
  final int dayNumber;
  final List<SharedActivity> activities;

  const SharedDay({
    required this.date,
    required this.title,
    required this.dayNumber,
    required this.activities,
  });

  factory SharedDay.fromMap(Map<String, dynamic> data) {
    final activities = (data['activities'] as List? ?? const [])
        .map(
          (activity) => SharedActivity.fromMap(
            Map<String, dynamic>.from(activity as Map),
          ),
        )
        .toList();

    return SharedDay(
      date: ItinerarySanitizer.asDateTime(data['date']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      title: data['title'] as String? ?? '',
      dayNumber: (data['dayNumber'] as num?)?.toInt() ?? 0,
      activities: activities,
    );
  }
}

class SharedActivity {
  final String type;
  final String title;
  final DateTime? time;
  final String? description;
  final String? locationName;
  final double? latitude;
  final double? longitude;

  const SharedActivity({
    required this.type,
    required this.title,
    this.time,
    this.description,
    this.locationName,
    this.latitude,
    this.longitude,
  });

  bool get isTransport => type == 'flight' || type == 'transport';

  String get emoji {
    switch (type) {
      case 'flight':
        return '✈️';
      case 'transport':
        return '🚆';
      case 'food':
        return '🍜';
      case 'bar':
        return '🍺';
      case 'place':
        return '🌳';
      case 'hotel':
        return '🏨';
      default:
        return '📝';
    }
  }

  factory SharedActivity.fromMap(Map<String, dynamic> data) {
    final type = data['type'] as String? ?? 'note';
    final isTransport = type == 'flight' || type == 'transport';

    return SharedActivity(
      type: type,
      title: data['title'] as String? ?? '',
      time: ItinerarySanitizer.asDateTime(data['time']),
      description: isTransport ? null : data['description'] as String?,
      locationName: isTransport ? null : data['locationName'] as String?,
      latitude: isTransport ? null : (data['latitude'] as num?)?.toDouble(),
      longitude: isTransport ? null : (data['longitude'] as num?)?.toDouble(),
    );
  }
}

class SavedItinerary {
  final String shareId;
  final DateTime savedAt;
  final String name;
  final String destination;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool available;

  const SavedItinerary({
    required this.shareId,
    required this.savedAt,
    required this.name,
    required this.destination,
    this.startDate,
    this.endDate,
    this.available = true,
  });

  SavedItinerary copyWith({bool? available}) {
    return SavedItinerary(
      shareId: shareId,
      savedAt: savedAt,
      name: name,
      destination: destination,
      startDate: startDate,
      endDate: endDate,
      available: available ?? this.available,
    );
  }

  factory SavedItinerary.fromMap(String shareId, Map<String, dynamic> data) {
    return SavedItinerary(
      shareId: data['shareId'] as String? ?? shareId,
      savedAt: ItinerarySanitizer.asDateTime(data['savedAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      name: data['name'] as String? ?? '',
      destination: data['destination'] as String? ?? '',
      startDate: ItinerarySanitizer.asDateTime(data['startDate']),
      endDate: ItinerarySanitizer.asDateTime(data['endDate']),
    );
  }
}
