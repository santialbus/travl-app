import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/home/presentation/widgets/trips_tab.dart';
import 'package:travl/features/trip/domain/entities/activity_entity.dart';
import 'package:travl/features/trip/presentation/providers/activities_provider.dart';
import 'package:travl/features/trip/presentation/widgets/activity_card.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump_app.dart';

ActivityEntity _activity() {
  return ActivityEntity(
    id: 'act-1',
    tripId: 'trip-1',
    dayId: 'day-1',
    title: 'Visit Senso-ji',
    type: ActivityType.place,
    isCompleted: false,
    orderIndex: 0,
    createdBy: 'user-1',
    createdAt: DateTime.utc(2026, 6, 1),
  );
}

void main() {
  testWidgets('activity card exposes a visible delete action', (tester) async {
    final activities = FakeActivityRemoteDataSource();

    await pumpApp(
      tester,
      Scaffold(
        body: ActivityCard(
          activity: _activity(),
          tripId: 'trip-1',
          dayId: 'day-1',
          userId: 'user-1',
        ),
      ),
      overrides: [
        ...defaultOverrides(),
        activityDataSourceProvider.overrideWithValue(activities),
      ],
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('activity-delete-act-1')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.get('delete_activity_q', 'en')), findsOneWidget);

    await tester.tap(find.text(AppStrings.get('delete', 'en')));
    await tester.pumpAndSettle();

    expect(activities.deleteCalls, 1);
    expect(activities.lastDeletedId, 'act-1');
  });

  testWidgets('trip card menu can delete a trip on desktop', (tester) async {
    final trips = FakeTripRepository(
      trip: testTrip(
        startDate: DateTime.now().add(const Duration(days: 2)),
        endDate: DateTime.now().add(const Duration(days: 6)),
      ),
    );

    await pumpApp(
      tester,
      const TripsTab(userId: 'user-1'),
      overrides: defaultOverrides(tripRepository: trips),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('trip-menu-trip-1')));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.get('delete', 'en')).last);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.get('delete_trip_q', 'en')), findsOneWidget);

    await tester.tap(find.text(AppStrings.get('delete', 'en')).last);
    await tester.pumpAndSettle();

    expect(trips.deleteCalls, 1);
    expect(trips.lastDeletedTripId, 'trip-1');

    await tester.pump(const Duration(seconds: 3));
  });
}
