import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/features/home/presentation/widgets/trips_tab.dart';
import 'package:travl/features/trip/domain/entities/trip_entity.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump_app.dart';

TripEntity _upcomingTrip({
  String ownerId = 'user-1',
}) {
  return testTrip(
    ownerId: ownerId,
    startDate: DateTime.now().add(const Duration(days: 2)),
    endDate: DateTime.now().add(const Duration(days: 6)),
  );
}

TripEntity _archivedTrip() {
  return testTrip(
    startDate: DateTime.now().subtract(const Duration(days: 20)),
    endDate: DateTime.now().subtract(const Duration(days: 16)),
  );
}

Future<void> _pumpTrips(
  WidgetTester tester,
  FakeTripRepository trips,
) async {
  await pumpApp(
    tester,
    const TripsTab(userId: 'user-1'),
    overrides: defaultOverrides(tripRepository: trips),
  );
  await tester.pumpAndSettle();
}

Future<void> _swipe(
  WidgetTester tester, {
  required Offset offset,
}) async {
  await tester.timedDrag(
    find.byType(Dismissible),
    offset,
    const Duration(milliseconds: 300),
  );
  await tester.pump();
}

ClipRRect _clipForTrip(WidgetTester tester, String tripId) {
  return tester.widget<ClipRRect>(find.byKey(Key('trip-card-clip-$tripId')));
}

void _expectSwipeBackgroundMatchesCard(
  WidgetTester tester, {
  required bool cardMayHaveMoved,
}) {
  const tripId = 'trip-1';
  final clipFinder = find.byKey(const Key('trip-card-clip-$tripId'));
  final backgroundFinder = find.byKey(const Key('trip-card-swipe-bg-$tripId'));
  final surfaceFinder = find.byKey(const Key('trip-card-surface-$tripId'));

  final clipRect = tester.getRect(clipFinder);
  final backgroundRect = tester.getRect(backgroundFinder);
  final surfaceSize = tester.getSize(surfaceFinder);

  expect(backgroundRect, clipRect);
  expect(surfaceSize, clipRect.size);
  if (!cardMayHaveMoved) {
    expect(tester.getRect(surfaceFinder), clipRect);
  }

  final background = tester.widget<DecoratedBox>(
    find.descendant(
      of: backgroundFinder,
      matching: find.byType(DecoratedBox),
    ),
  );
  final backgroundDecoration = background.decoration as BoxDecoration;
  expect(backgroundDecoration.borderRadius, BorderRadius.circular(20));

  final surface = tester.widget<Container>(surfaceFinder);
  final surfaceDecoration = surface.decoration! as BoxDecoration;
  expect(surfaceDecoration.borderRadius, BorderRadius.circular(20));
  expect(
    _clipForTrip(tester, tripId).borderRadius,
    BorderRadius.circular(20),
  );
}

void main() {
  testWidgets(
      'swipe background is clipped to the card radius in both directions',
      (tester) async {
    await _pumpTrips(tester, FakeTripRepository(trip: _upcomingTrip()));

    _expectSwipeBackgroundMatchesCard(tester, cardMayHaveMoved: false);

    await _swipe(tester, offset: const Offset(120, 0));
    expect(find.byType(Dismissible), findsOneWidget);
    expect(find.text(AppStrings.get('edit', 'en')), findsOneWidget);
    _expectSwipeBackgroundMatchesCard(tester, cardMayHaveMoved: true);
    expect(
      find.descendant(
        of: find.byKey(const Key('trip-card-clip-trip-1')),
        matching: find.byKey(const Key('trip-card-swipe-bg-trip-1')),
      ),
      findsOneWidget,
    );

    await tester.pumpAndSettle();

    await _swipe(tester, offset: const Offset(-120, 0));
    expect(find.byType(Dismissible), findsOneWidget);
    expect(find.text(AppStrings.get('delete', 'en')), findsOneWidget);
    _expectSwipeBackgroundMatchesCard(tester, cardMayHaveMoved: true);

    await tester.pumpAndSettle();
  });

  testWidgets('archived trip cards are fully opaque', (tester) async {
    await _pumpTrips(tester, FakeTripRepository(trip: _archivedTrip()));

    await tester.tap(find.text(AppStrings.get('archived', 'en')));
    await tester.pumpAndSettle();

    expect(find.text('Lisbon'), findsOneWidget);
    expect(find.text(AppStrings.get('archived', 'en')), findsWidgets);

    final surface = tester.widget<Container>(
      find.byKey(const Key('trip-card-surface-trip-1')),
    );
    final decoration = surface.decoration! as BoxDecoration;
    expect(decoration.color!.a, 1.0);

    final faded = tester.widgetList<Opacity>(find.byType(Opacity)).where(
          (opacity) => opacity.opacity < 1,
        );
    expect(faded, isEmpty);
  });

  testWidgets('delete success message waits until the operation completes',
      (tester) async {
    final trips = FakeTripRepository(trip: _upcomingTrip())
      ..deleteCompleter = Completer<void>();

    await _pumpTrips(tester, trips);

    await tester.fling(
      find.byType(Dismissible),
      const Offset(-500, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.get('delete_trip_q', 'en')), findsOneWidget);
    await tester.tap(find.text(AppStrings.get('delete', 'en')).last);
    await tester.pump();
    await tester.pump();

    expect(trips.deleteCalls, 1);
    expect(find.byKey(const Key('trip-card-loading-trip-1')), findsOneWidget);
    expect(
      find.text(
          AppStrings.get('trip_deleted', 'en', params: {'name': 'Lisbon'})),
      findsNothing,
    );
    expect(find.text('Lisbon'), findsOneWidget);

    trips.deleteCompleter!.complete();
    await tester.pumpAndSettle();

    expect(
      find.text(
          AppStrings.get('trip_deleted', 'en', params: {'name': 'Lisbon'})),
      findsOneWidget,
    );
    expect(find.text('Lisbon'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('leave success message waits until the operation completes',
      (tester) async {
    final trips = FakeTripRepository(trip: _upcomingTrip(ownerId: 'user-2'))
      ..leaveCompleter = Completer<void>();

    await _pumpTrips(tester, trips);

    await tester.tap(find.byKey(const Key('trip-menu-trip-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.get('leave', 'en')).last);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.get('leave_trip_q', 'en')), findsOneWidget);
    await tester.tap(find.text(AppStrings.get('leave', 'en')).last);
    await tester.pump();
    await tester.pump();

    expect(trips.leaveCalls, 1);
    expect(find.byKey(const Key('trip-card-loading-trip-1')), findsOneWidget);
    expect(
      find.text(AppStrings.get('left_trip', 'en', params: {'name': 'Lisbon'})),
      findsNothing,
    );

    trips.leaveCompleter!.complete();
    await tester.pumpAndSettle();

    expect(
      find.text(AppStrings.get('left_trip', 'en', params: {'name': 'Lisbon'})),
      findsOneWidget,
    );
    expect(find.text('Lisbon'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('failed delete keeps the trip and shows an error',
      (tester) async {
    final trips = FakeTripRepository(trip: _upcomingTrip())
      ..deleteError = Exception('firestore down');

    await _pumpTrips(tester, trips);

    await tester.tap(find.byKey(const Key('trip-menu-trip-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.get('delete', 'en')).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.get('delete', 'en')).last);
    await tester.pumpAndSettle();

    expect(trips.deleteCalls, 1);
    expect(find.text('Lisbon'), findsOneWidget);
    expect(
      find.text(
        AppStrings.get('delete_trip_failed', 'en', params: {'name': 'Lisbon'}),
      ),
      findsOneWidget,
    );
    expect(
      find.text(
          AppStrings.get('trip_deleted', 'en', params: {'name': 'Lisbon'})),
      findsNothing,
    );

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('failed leave keeps the trip and shows an error', (tester) async {
    final trips = FakeTripRepository(trip: _upcomingTrip(ownerId: 'user-2'))
      ..leaveError = Exception('firestore down');

    await _pumpTrips(tester, trips);

    await tester.fling(
      find.byType(Dismissible),
      const Offset(-500, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.get('leave_trip_q', 'en')), findsOneWidget);
    await tester.tap(find.text(AppStrings.get('leave', 'en')).last);
    await tester.pumpAndSettle();

    expect(trips.leaveCalls, 1);
    expect(find.text('Lisbon'), findsOneWidget);
    expect(
      find.text(
        AppStrings.get('leave_trip_failed', 'en', params: {'name': 'Lisbon'}),
      ),
      findsOneWidget,
    );
    expect(
      find.text(AppStrings.get('left_trip', 'en', params: {'name': 'Lisbon'})),
      findsNothing,
    );

    await tester.pump(const Duration(seconds: 3));
  });
}
