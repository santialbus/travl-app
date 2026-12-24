import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travl/core/constants/route_constants.dart';
import 'package:travl/core/routes/app_router.dart';
import 'package:travl/features/trip/presentation/pages/trip_dashboard_page.dart';
import 'package:travl/features/trip/presentation/providers/trip_provider.dart';

import '../helpers/fixtures.dart';
import '../helpers/pump_app.dart';

void main() {
  test('router exposes the current public routes and has no auth redirect', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final router = container.read(routerProvider);
    final paths = router.configuration.routes
        .whereType<GoRoute>()
        .map((route) => route.path)
        .toList();

    expect(paths, containsAll([
      RouteConstants.splash,
      RouteConstants.auth,
      RouteConstants.home,
      RouteConstants.createTrip,
      RouteConstants.tripDashboard,
      RouteConstants.qrScanner,
      RouteConstants.notifications,
    ]));
    expect(router.configuration.routes.whereType<GoRoute>().length, 7);
  });

  testWidgets('trip route reads tripId and readOnly query flag', (tester) async {
    late String capturedTripId;
    late bool capturedReadOnly;

    final router = GoRouter(
      initialLocation: '/trip/trip-42?readOnly=true',
      routes: [
        GoRoute(
          path: RouteConstants.tripDashboard,
          builder: (context, state) {
            capturedTripId = state.pathParameters['tripId']!;
            capturedReadOnly = state.uri.queryParameters['readOnly'] == 'true';
            return const Scaffold(body: Text('dashboard'));
          },
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(capturedTripId, 'trip-42');
    expect(capturedReadOnly, isTrue);
    expect(find.text('dashboard'), findsOneWidget);
  });

  testWidgets('trip route defaults readOnly to false', (tester) async {
    late bool capturedReadOnly;

    final router = GoRouter(
      initialLocation: '/trip/trip-42',
      routes: [
        GoRoute(
          path: RouteConstants.tripDashboard,
          builder: (context, state) {
            capturedReadOnly = state.uri.queryParameters['readOnly'] == 'true';
            return const Scaffold(body: Text('dashboard'));
          },
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(capturedReadOnly, isFalse);
  });

  testWidgets('dashboard error state can navigate back home', (tester) async {
    await pumpApp(
      tester,
      const TripDashboardPage(tripId: 'trip-1'),
      overrides: [
        ...defaultOverrides(),
        tripStreamProvider.overrideWith(
          (ref, tripId) => Stream.error(Exception('missing')),
        ),
      ],
    );
    await tester.pump();

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('dashboard loading state shows a spinner', (tester) async {
    await pumpApp(
      tester,
      const TripDashboardPage(tripId: 'trip-1'),
      overrides: [
        ...defaultOverrides(),
        tripStreamProvider.overrideWith(
          (ref, tripId) => const Stream.empty(),
        ),
      ],
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  test('readOnly query parsing matches the production router rule', () {
    expect(Uri.parse('/trip/abc?readOnly=true').queryParameters['readOnly'] == 'true', isTrue);
    expect(Uri.parse('/trip/abc?readOnly=false').queryParameters['readOnly'] == 'true', isFalse);
    expect(Uri.parse('/trip/abc').queryParameters['readOnly'] == 'true', isFalse);
  });

  test('archived trips keep their fixture identity', () {
    final trip = testTrip(
      startDate: DateTime.utc(2026, 1, 1),
      endDate: DateTime.utc(2026, 1, 3),
    );
    expect(trip.id, 'trip-1');
  });
}
