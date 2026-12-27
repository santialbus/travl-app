import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/core/providers/connectivity_provider.dart';
import 'package:travl/core/services/geocoding_service.dart';
import 'package:travl/features/trip/domain/entities/activity_entity.dart';
import 'package:travl/features/trip/presentation/providers/activities_provider.dart';
import 'package:travl/features/trip/presentation/widgets/add_activity_bottom_sheet.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

const _sensoji = GeocodingResult(
  latitude: 35.7148,
  longitude: 139.7967,
  displayName: 'Senso-ji, Taito City, Tokyo, Japan',
);

ActivityEntity _activity() {
  return ActivityEntity(
    id: 'act-1',
    tripId: 'trip-1',
    dayId: 'day-1',
    title: 'Visit Senso-ji',
    type: ActivityType.place,
    description: 'Arrive early',
    locationName: 'Senso-ji',
    latitude: 35.7148,
    longitude: 139.7967,
    mapsUrl: 'https://www.google.com/maps/search/?api=1&query=35.7148,139.7967',
    isCompleted: false,
    orderIndex: 0,
    createdBy: 'user-1',
    createdAt: DateTime.utc(2026, 6, 1),
  );
}

void main() {
  testWidgets('selecting a Nominatim suggestion stores coordinates and mapsUrl',
      (tester) async {
    final places = FakePlaceSearchService(results: const [_sensoji]);
    final activities = FakeActivityRemoteDataSource();

    await pumpApp(
      tester,
      const Scaffold(
        body: AddActivityBottomSheet(
          tripId: 'trip-1',
          dayId: 'day-1',
          userId: 'user-1',
        ),
      ),
      overrides: [
        ...defaultOverrides(placeSearchService: places),
        activityDataSourceProvider.overrideWithValue(activities),
      ],
    );

    await tester.enterText(
      find.widgetWithText(
          TextFormField, AppStrings.get('title_required_label', 'en')),
      'Temple visit',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Senso',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();

    expect(places.searchCalls, 1);
    expect(find.text(_sensoji.displayName), findsOneWidget);

    await tester.tap(find.text(_sensoji.displayName));
    await tester.pump();

    await tester.tap(find.text(AppStrings.get('add_activity', 'en')).last);
    await tester.pumpAndSettle();

    expect(activities.lastCreate, isNotNull);
    expect(activities.lastCreate!['locationName'], _sensoji.displayName);
    expect(activities.lastCreate!['latitude'], 35.7148);
    expect(activities.lastCreate!['longitude'], 139.7967);
    expect(
      activities.lastCreate!['mapsUrl'],
      'https://www.google.com/maps/search/?api=1&query=35.7148,139.7967',
    );
  });

  testWidgets('free-text location is saved without coordinates',
      (tester) async {
    final places = FakePlaceSearchService(results: const []);
    final activities = FakeActivityRemoteDataSource();

    await pumpApp(
      tester,
      const Scaffold(
        body: AddActivityBottomSheet(
          tripId: 'trip-1',
          dayId: 'day-1',
          userId: 'user-1',
        ),
      ),
      overrides: [
        ...defaultOverrides(placeSearchService: places),
        activityDataSourceProvider.overrideWithValue(activities),
      ],
    );

    await tester.enterText(
      find.widgetWithText(
          TextFormField, AppStrings.get('title_required_label', 'en')),
      'Picnic',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Hidden garden');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();

    expect(find.text(AppStrings.get('location_search_empty', 'en')),
        findsOneWidget);

    await tester.tap(find.text(AppStrings.get('add_activity', 'en')).last);
    await tester.pumpAndSettle();

    expect(activities.lastCreate!['locationName'], 'Hidden garden');
    expect(activities.lastCreate!['latitude'], isNull);
    expect(activities.lastCreate!['longitude'], isNull);
    expect(
      activities.lastCreate!['mapsUrl'],
      'https://www.google.com/maps/search/?api=1&query=Hidden%20garden',
    );
  });

  testWidgets('editing keeps existing coordinates when location is unchanged',
      (tester) async {
    final activities = FakeActivityRemoteDataSource();

    await pumpApp(
      tester,
      Scaffold(
        body: AddActivityBottomSheet(
          tripId: 'trip-1',
          dayId: 'day-1',
          userId: 'user-1',
          activityToEdit: _activity(),
        ),
      ),
      overrides: [
        ...defaultOverrides(),
        activityDataSourceProvider.overrideWithValue(activities),
      ],
    );

    await tester.tap(find.text(AppStrings.get('save_changes', 'en')));
    await tester.pumpAndSettle();

    expect(activities.lastUpdate, isNotNull);
    expect(activities.lastUpdate!['locationName'], 'Senso-ji');
    expect(activities.lastUpdate!['latitude'], 35.7148);
    expect(activities.lastUpdate!['longitude'], 139.7967);
  });

  testWidgets('offline search shows a message and still allows free text',
      (tester) async {
    final places = FakePlaceSearchService(results: const [_sensoji]);

    await pumpApp(
      tester,
      const Scaffold(
        body: AddActivityBottomSheet(
          tripId: 'trip-1',
          dayId: 'day-1',
          userId: 'user-1',
        ),
      ),
      overrides: [
        ...defaultOverrides(placeSearchService: places),
        isOnlineProvider.overrideWith((ref) => false),
      ],
    );

    await tester.enterText(find.byType(TextFormField).at(1), 'Senso');
    await tester.pump();

    expect(find.text(AppStrings.get('location_search_offline', 'en')),
        findsOneWidget);
    expect(places.searchCalls, 0);
    await tester.pump(const Duration(milliseconds: 500));
  });
}
