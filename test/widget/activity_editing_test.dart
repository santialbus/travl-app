import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/trip/domain/entities/activity_entity.dart';
import 'package:travl/features/trip/domain/entities/day_entity.dart';
import 'package:travl/features/trip/presentation/providers/activities_provider.dart';
import 'package:travl/features/trip/presentation/widgets/activity_card.dart';
import 'package:travl/features/trip/presentation/widgets/add_activity_bottom_sheet.dart';
import 'package:travl/features/trip/presentation/widgets/day_section.dart';

import '../helpers/pump_app.dart';

ActivityEntity _activity({
  String title = 'Visit Senso-ji',
  String? locationName = 'Senso-ji',
  String? description = 'Arrive early',
  String? mapsUrl =
      'https://www.google.com/maps/search/?api=1&query=Senso-ji',
  double? latitude,
  double? longitude,
  String? flightNumber,
  ActivityType type = ActivityType.place,
}) {
  return ActivityEntity(
    id: 'act-1',
    tripId: 'trip-1',
    dayId: 'day-1',
    title: title,
    type: type,
    description: description,
    locationName: locationName,
    latitude: latitude,
    longitude: longitude,
    mapsUrl: mapsUrl,
    isCompleted: false,
    orderIndex: 0,
    createdBy: 'user-1',
    createdAt: DateTime.utc(2026, 6, 1),
    flightNumber: flightNumber,
  );
}

void main() {
  testWidgets('tapping an activity opens details and edit when permitted',
      (tester) async {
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
      overrides: defaultOverrides(),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Visit Senso-ji'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.get('edit', 'en')), findsOneWidget);
    expect(find.text('Senso-ji'), findsWidgets);

    await tester.tap(find.text(AppStrings.get('edit', 'en')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.get('edit_activity', 'en')), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Visit Senso-ji'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Senso-ji'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Arrive early'), findsOneWidget);
  });

  testWidgets('edit sheet prefills title, location and notes', (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: AddActivityBottomSheet(
          tripId: 'trip-1',
          dayId: 'day-1',
          userId: 'user-1',
          activityToEdit: _activity(
            latitude: 35.7148,
            longitude: 139.7967,
            mapsUrl:
                'https://www.google.com/maps/search/?api=1&query=35.7148,139.7967',
          ),
        ),
      ),
      overrides: defaultOverrides(),
    );
    await tester.pump();

    expect(find.text(AppStrings.get('edit_activity', 'en')), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Visit Senso-ji'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Senso-ji'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Arrive early'), findsOneWidget);
  });

  testWidgets('activity card shows a map icon for a text location',
      (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: ActivityCard(
          activity: _activity(mapsUrl: null),
          tripId: 'trip-1',
          dayId: 'day-1',
          userId: 'user-1',
        ),
      ),
      overrides: defaultOverrides(),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byIcon(Icons.map_outlined), findsOneWidget);
  });

  testWidgets('timeline day header translates DAY for Spanish', (tester) async {
    final day = DayEntity(
      id: 'day-1',
      tripId: 'trip-1',
      date: DateTime(2026, 12, 26),
      title: 'Day 1',
      dayNumber: 1,
    );

    await pumpApp(
      tester,
      Scaffold(
        body: DaySection(
          day: day,
          tripId: 'trip-1',
          userId: 'user-1',
          allDays: [day],
        ),
      ),
      overrides: [
        ...defaultOverrides(languageCode: 'es'),
        dayActivitiesProvider.overrideWith(
          (ref, dayId) => Stream.value([_activity()]),
        ),
      ],
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('DÍA 1'), findsOneWidget);
    expect(find.textContaining('DAY 1'), findsNothing);
  });
}
