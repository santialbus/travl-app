import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/share/domain/itinerary_sanitizer.dart';
import 'package:travl/features/share/domain/share_id.dart';
import 'package:travl/features/share/domain/share_link.dart';

void main() {
  const forbiddenValues = [
    'SECRET-BOOKING-XYZ',
    'IB3456SECRET',
    'AVE999SECRET',
    'RenfeSecretCo',
    'owner-secret-uid',
    'member-secret-uid',
    'secret@travl.app',
    'TRVL-SECRET99',
    'trip-secret-id',
    'activity-secret-id',
    'day-secret-id',
    'https://cover.example/secret.jpg',
    'PT',
  ];

  Map<String, dynamic> forbiddenTrip() => {
        'id': 'trip-secret-id',
        'name': 'Lisbon weekend',
        'destination': 'Lisbon',
        'countryCode': 'PT',
        'coverImage': 'https://cover.example/secret.jpg',
        'startDate': DateTime.utc(2026, 6, 1),
        'endDate': DateTime.utc(2026, 6, 3),
        'ownerId': 'owner-secret-uid',
        'inviteCode': 'TRVL-SECRET99',
        'members': [
          {'userId': 'member-secret-uid', 'role': 'host'},
        ],
        'memberIds': ['owner-secret-uid'],
        'email': 'secret@travl.app',
        'shareId': 'should-not-leak-share',
      };

  List<Map<String, dynamic>> forbiddenDays() => [
        {
          'id': 'day-secret-id',
          'tripId': 'trip-secret-id',
          'date': DateTime.utc(2026, 6, 1),
          'title': 'Day 1',
          'dayNumber': 1,
        },
      ];

  List<Map<String, dynamic>> forbiddenActivities() => [
        {
          'id': 'activity-secret-id',
          'tripId': 'trip-secret-id',
          'dayId': 'day-secret-id',
          'title': 'Lunch at Time Out',
          'type': 'food',
          'description': 'Meet at the market',
          'time': DateTime.utc(2026, 6, 1, 13),
          'locationName': 'Time Out Market',
          'latitude': 38.7,
          'longitude': -9.14,
          'mapsUrl': 'https://maps.example/secret',
          'isCompleted': true,
          'orderIndex': 1,
          'createdBy': 'owner-secret-uid',
          'createdAt': DateTime.utc(2026, 5, 1),
          'bookingReference': 'SECRET-BOOKING-XYZ',
          'flightNumber': 'IB3456SECRET',
          'trainNumber': 'AVE999SECRET',
          'transportCompany': 'RenfeSecretCo',
        },
        {
          'id': 'flight-secret-id',
          'tripId': 'trip-secret-id',
          'dayId': 'day-secret-id',
          'title': 'Flight to Lisbon',
          'type': 'flight',
          'description': 'Seat 12A SECRET-BOOKING-XYZ',
          'time': DateTime.utc(2026, 6, 1, 8),
          'locationName': 'LIS airport',
          'latitude': 38.77,
          'longitude': -9.13,
          'isCompleted': false,
          'orderIndex': 0,
          'createdBy': 'owner-secret-uid',
          'flightNumber': 'IB3456SECRET',
          'bookingReference': 'SECRET-BOOKING-XYZ',
          'transportCompany': 'RenfeSecretCo',
        },
        {
          'id': 'train-secret-id',
          'tripId': 'trip-secret-id',
          'dayId': 'day-secret-id',
          'title': 'Train to Porto',
          'type': 'transport',
          'description': 'Carriage 4',
          'time': DateTime.utc(2026, 6, 1, 18),
          'locationName': 'Santa Apolonia',
          'trainNumber': 'AVE999SECRET',
          'transportCompany': 'RenfeSecretCo',
          'bookingReference': 'SECRET-BOOKING-XYZ',
          'createdBy': 'owner-secret-uid',
          'isCompleted': false,
          'orderIndex': 2,
        },
        {
          'id': 'expense-secret-id',
          'tripId': 'trip-secret-id',
          'dayId': 'day-secret-id',
          'title': 'Dinner expense',
          'type': 'expense',
          'description': 'Split the bill',
          'createdBy': 'owner-secret-uid',
          'isCompleted': false,
          'orderIndex': 3,
        },
      ];

  test('share ids are url-safe and at least 22 characters', () {
    final id = ShareId.generate();
    expect(id.length, greaterThanOrEqualTo(22));
    expect(ShareId.isValid(id), isTrue);
    expect(id.contains('+'), isFalse);
    expect(id.contains('/'), isFalse);
  });

  test('share links use the hash route', () {
    expect(
      ShareLink.forShareId(
        'abcdefghijklmnopqrstuv',
        base: Uri.parse('https://travl.example'),
      ),
      'https://travl.example/#/share/abcdefghijklmnopqrstuv',
    );
  });

  test('sanitizer keeps only allowlisted public fields', () {
    final copy = ItinerarySanitizer.buildPublicCopy(
      trip: forbiddenTrip(),
      days: forbiddenDays(),
      activities: forbiddenActivities(),
      updatedAt: DateTime.utc(2026, 6, 1, 12),
    );

    expect(copy.keys.toSet(), ItinerarySanitizer.rootKeys);
    expect(copy['name'], 'Lisbon weekend');
    expect(copy['destination'], 'Lisbon');

    final encoded = jsonEncode(copy);
    for (final value in forbiddenValues) {
      expect(encoded.contains(value), isFalse, reason: 'leaked value $value');
    }
    for (final key in ItinerarySanitizer.forbiddenKeys) {
      expect(encoded.contains('"$key"'), isFalse, reason: 'leaked key $key');
    }

    _assertNoForbiddenKeys(copy);

    final days = copy['days'] as List;
    expect(days, hasLength(1));
    final activities = (days.first as Map)['activities'] as List;
    expect(activities, hasLength(3));

    final flight = activities.cast<Map>().firstWhere(
          (activity) => activity['title'] == 'Flight to Lisbon',
        );
    expect(flight.keys.toSet(), {'type', 'title', 'time'});
    expect(flight.containsKey('description'), isFalse);
    expect(flight.containsKey('locationName'), isFalse);

    final train = activities.cast<Map>().firstWhere(
          (activity) => activity['title'] == 'Train to Porto',
        );
    expect(train.keys.toSet(), {'type', 'title', 'time'});

    expect(
      activities.cast<Map>().any((activity) => activity['type'] == 'expense'),
      isFalse,
    );

    final food = activities.cast<Map>().firstWhere(
          (activity) => activity['title'] == 'Lunch at Time Out',
        );
    expect(food['description'], 'Meet at the market');
    expect(food['locationName'], 'Time Out Market');
    expect(food.containsKey('bookingReference'), isFalse);
  });

  test('firestore payload stays on the public allowlist', () {
    final copy = ItinerarySanitizer.buildPublicCopy(
      trip: forbiddenTrip(),
      days: forbiddenDays(),
      activities: forbiddenActivities(),
    );
    final payload = ItinerarySanitizer.toFirestorePayload(copy);
    expect(payload.keys.toSet(), ItinerarySanitizer.rootKeys);
    expect(payload['startDate'], isA<Timestamp>());
    _assertNoForbiddenKeys(payload);
  });
}

void _assertNoForbiddenKeys(dynamic node) {
  if (node is Map) {
    for (final entry in node.entries) {
      expect(
        ItinerarySanitizer.forbiddenKeys.contains(entry.key),
        isFalse,
        reason: 'forbidden key ${entry.key}',
      );
      _assertNoForbiddenKeys(entry.value);
    }
  } else if (node is Iterable) {
    for (final item in node) {
      _assertNoForbiddenKeys(item);
    }
  }
}
