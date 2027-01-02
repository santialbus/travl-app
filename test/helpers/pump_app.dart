import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travl/core/providers/connectivity_provider.dart';
import 'package:travl/features/notifications/presentation/providers/notification_provider.dart';
import 'package:travl/core/providers/locale_provider.dart';
import 'package:travl/core/providers/place_search_provider.dart';
import 'package:travl/core/theme/app_theme.dart';
import 'package:travl/features/auth/presentation/providers/auth_provider.dart';
import 'package:travl/features/passport/data/passport_country_backfill.dart';
import 'package:travl/features/passport/presentation/providers/passport_provider.dart';
import 'package:travl/features/trip/presentation/providers/trip_provider.dart';
import 'package:travl/features/trip/presentation/providers/user_avatar_provider.dart';
import 'package:travl/features/trip/presentation/providers/users_provider.dart';
import 'package:travl/features/share/presentation/providers/share_provider.dart';

import 'fakes.dart';
import 'fixtures.dart';

List<Override> defaultOverrides({
  FakeAuthRepository? authRepository,
  FakeTripRepository? tripRepository,
  FakePlaceSearchService? placeSearchService,
  FakeShareRepository? shareRepository,
  String languageCode = 'en',
}) {
  final auth = authRepository ?? FakeAuthRepository(currentUser: testUser());
  final trips = tripRepository ?? FakeTripRepository();
  final places = placeSearchService ?? FakePlaceSearchService();
  final shares = shareRepository ?? FakeShareRepository();

  return [
    authRepositoryProvider.overrideWithValue(auth),
    tripRepositoryProvider.overrideWithValue(trips),
    shareRepositoryProvider.overrideWithValue(shares),
    currentUserProvider.overrideWith((ref) async => auth.currentUser),
    authStateProvider.overrideWith((ref) => Stream.value(auth.currentUser)),
    effectiveLanguageCodeProvider.overrideWith((ref) => languageCode),
    placeSearchServiceProvider.overrideWithValue(places),
    citySearchServiceProvider.overrideWithValue(places),
    isOnlineProvider.overrideWith((ref) => true),
    connectivityProvider.overrideWith((ref) => Stream.value(true)),
    notificationDataSourceProvider.overrideWithValue(
      FakeNotificationRemoteDataSource(),
    ),
    passportCountryBackfillProvider.overrideWithValue(
      PassportCountryBackfill(
        lookup: (_) async => null,
        writeCountryCode: (_, __) async {},
        delay: (_) async {},
      ),
    ),
    userAvatarProvider.overrideWith((ref, userId) => Stream.value(null)),
    userNameProvider.overrideWith((ref, userId) async {
      if (userId == 'user-1') return 'Ada';
      if (userId == 'user-2') return 'Quinn';
      if (userId == 'user-3') return 'Mia';
      return 'Unknown';
    }),
    userNicknameProvider.overrideWith((ref, userId) async {
      if (userId == 'user-1') return 'ada';
      if (userId == 'user-2') return 'quinn';
      if (userId == 'user-3') return 'mia';
      return null;
    }),
  ];
}

Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  String initialLocation = '/',
  Size size = const Size(1200, 2400),
  ThemeData? theme,
  ThemeData? darkTheme,
  ThemeMode themeMode = ThemeMode.light,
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
        path: '/trip/:tripId/share-preview',
        builder: (context, state) => Scaffold(
          body: Text('share-preview:${state.pathParameters['tripId']}'),
        ),
      ),
      GoRoute(
        path: '/share/:shareId',
        builder: (context, state) => Scaffold(
          body: Text('share:${state.pathParameters['shareId']}'),
        ),
      ),
      GoRoute(
        path: '/qr-scanner',
        builder: (context, state) => const Scaffold(body: Text('qr')),
      ),
    ],
  );

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: theme ?? AppTheme.lightTheme,
        darkTheme: darkTheme ?? AppTheme.darkTheme,
        themeMode: themeMode,
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
}
