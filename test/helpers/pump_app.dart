import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travl/core/providers/locale_provider.dart';
import 'package:travl/core/theme/app_theme.dart';
import 'package:travl/features/auth/presentation/providers/auth_provider.dart';
import 'package:travl/features/trip/presentation/providers/trip_provider.dart';

import 'fakes.dart';
import 'fixtures.dart';

List<Override> defaultOverrides({
  FakeAuthRepository? authRepository,
  FakeTripRepository? tripRepository,
  String languageCode = 'en',
}) {
  final auth = authRepository ?? FakeAuthRepository(currentUser: testUser());
  final trips = tripRepository ?? FakeTripRepository();

  return [
    authRepositoryProvider.overrideWithValue(auth),
    tripRepositoryProvider.overrideWithValue(trips),
    currentUserProvider.overrideWith((ref) async => auth.currentUser),
    authStateProvider.overrideWith((ref) => Stream.value(auth.currentUser)),
    effectiveLanguageCodeProvider.overrideWith((ref) => languageCode),
  ];
}

Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  String initialLocation = '/',
}) async {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => child,
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const Scaffold(body: Text('auth')),
      ),
      GoRoute(
        path: '/trip/:tripId',
        builder: (context, state) => Scaffold(
          body: Text('trip:${state.pathParameters['tripId']}'),
        ),
      ),
      GoRoute(
        path: '/qr-scanner',
        builder: (context, state) => const Scaffold(body: Text('qr')),
      ),
    ],
  );

  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
}
