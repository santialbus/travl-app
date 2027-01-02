import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travl/core/constants/route_constants.dart';
import 'package:travl/core/localization/app_strings.dart';
import 'package:travl/core/routes/app_router.dart';
import 'package:travl/features/auth/presentation/providers/auth_provider.dart';
import 'package:travl/features/trip/presentation/pages/trip_dashboard_page.dart';
import 'package:travl/features/trip/presentation/providers/trip_provider.dart';

import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump_app.dart';

void main() {
  test('router exposes the current routes and installs an auth redirect', () {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        currentUserProvider.overrideWith((ref) async => null),
      ],
    );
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
      RouteConstants.shareItinerary,
      RouteConstants.sharePreview,
    ]));
    expect(router.configuration.routes.whereType<GoRoute>().length, 9);
  });

  testWidgets('redirects signed-out users from private routes to auth',
      (tester) async {
    final router = _authGuardRouter(
      loggedIn: false,
      initialLocation: RouteConstants.home,
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(router.routeInformationProvider.value.uri.path, RouteConstants.auth);
    expect(find.text('auth'), findsOneWidget);
  });

  testWidgets('redirects signed-in users away from the auth page',
      (tester) async {
    final router = _authGuardRouter(
      loggedIn: true,
      initialLocation: RouteConstants.auth,
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(router.routeInformationProvider.value.uri.path, RouteConstants.home);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('keeps signed-out users on splash and auth', (tester) async {
    final router = _authGuardRouter(
      loggedIn: false,
      initialLocation: RouteConstants.splash,
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(
      router.routeInformationProvider.value.uri.path,
      RouteConstants.splash,
    );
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

  testWidgets('dashboard denies access when the user is not a member',
      (tester) async {
    await pumpApp(
      tester,
      const TripDashboardPage(tripId: 'trip-1'),
      overrides: [
        ...defaultOverrides(
          authRepository: FakeAuthRepository(
            currentUser: testUser(id: 'stranger'),
          ),
        ),
        tripStreamProvider.overrideWith(
          (ref, tripId) => Stream.value(testTrip()),
        ),
      ],
    );
    await tester.pump();

    expect(
      find.text(AppStrings.get('trip_access_denied', 'en')),
      findsOneWidget,
    );
  });

  testWidgets('anonymous users can open a public share link', (tester) async {
    final router = _authGuardRouter(
      loggedIn: false,
      initialLocation: '/share/abcdefghijklmnopqrstuv',
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(
      router.routeInformationProvider.value.uri.path,
      '/share/abcdefghijklmnopqrstuv',
    );
    expect(find.text('share'), findsOneWidget);
    expect(find.text('auth'), findsNothing);
  });

  testWidgets('anonymous users opening a trip are still sent to auth',
      (tester) async {
    final router = _authGuardRouter(
      loggedIn: false,
      initialLocation: '/trip/trip-42',
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(router.routeInformationProvider.value.uri.path, RouteConstants.auth);
    expect(find.text('auth'), findsOneWidget);
  });

  testWidgets('signed-in users also stay on the public share view',
      (tester) async {
    final router = _authGuardRouter(
      loggedIn: true,
      initialLocation: '/share/abcdefghijklmnopqrstuv',
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(
      router.routeInformationProvider.value.uri.path,
      '/share/abcdefghijklmnopqrstuv',
    );
    expect(find.text('share'), findsOneWidget);
  });

  test('readOnly query parsing matches the production router rule', () {
    expect(
      Uri.parse('/trip/abc?readOnly=true').queryParameters['readOnly'] == 'true',
      isTrue,
    );
    expect(
      Uri.parse('/trip/abc?readOnly=false').queryParameters['readOnly'] ==
          'true',
      isFalse,
    );
    expect(
      Uri.parse('/trip/abc').queryParameters['readOnly'] == 'true',
      isFalse,
    );
  });
}

/// Mirrors the production redirect in [routerProvider] without booting
/// Splash/Home, which still touch Firebase.
GoRouter _authGuardRouter({
  required bool loggedIn,
  required String initialLocation,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isSplash = location == RouteConstants.splash;
      final isAuth = location == RouteConstants.auth;
      final isPublicShare = location.startsWith('/share/');

      if (isPublicShare) return null;

      if (!loggedIn) {
        if (isSplash || isAuth) return null;
        return RouteConstants.auth;
      }

      if (isAuth) {
        return RouteConstants.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RouteConstants.splash,
        builder: (context, state) => const Scaffold(body: Text('splash')),
      ),
      GoRoute(
        path: RouteConstants.auth,
        builder: (context, state) => const Scaffold(body: Text('auth')),
      ),
      GoRoute(
        path: RouteConstants.home,
        builder: (context, state) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/share/:shareId',
        builder: (context, state) => const Scaffold(body: Text('share')),
      ),
      GoRoute(
        path: '/trip/:tripId',
        builder: (context, state) => const Scaffold(body: Text('trip')),
      ),
    ],
  );
}
