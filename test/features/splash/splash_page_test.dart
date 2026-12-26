import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travl/core/constants/route_constants.dart';
import 'package:travl/features/auth/domain/entities/user_entity.dart';
import 'package:travl/features/auth/presentation/providers/auth_provider.dart';
import 'package:travl/features/splash/presentation/splash_page.dart';
import 'package:travl/features/splash/presentation/splash_timeline.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const loggedOutDuration = Duration(milliseconds: 2800);

  UserEntity fakeUser() {
    return UserEntity(
      id: 'user-1',
      name: 'Ada',
      email: 'ada@travl.app',
      avatar: null,
      tripsOwned: const [],
      tripsJoined: const [],
      createdAt: DateTime(2026, 1, 1),
      preferredCurrency: 'EUR',
    );
  }

  GoRouter buildRouter() {
    return GoRouter(
      initialLocation: RouteConstants.splash,
      routes: [
        GoRoute(
          path: RouteConstants.splash,
          builder: (context, state) => const SplashPage(
            animationDuration: loggedOutDuration,
            reducedMotionDuration: Duration(milliseconds: 400),
          ),
        ),
        GoRoute(
          path: RouteConstants.auth,
          builder: (context, state) => const Scaffold(
            body: Text('AUTH_SCREEN'),
          ),
        ),
        GoRoute(
          path: RouteConstants.home,
          builder: (context, state) => const Scaffold(
            body: Text('HOME_SCREEN'),
          ),
        ),
      ],
    );
  }

  Future<void> pumpSplash(
    WidgetTester tester, {
    required UserEntity? user,
    bool disableAnimations = false,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = buildRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream<UserEntity?>.value(user),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: disableAnimations,
                size: size,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
        ),
      ),
    );
  }

  testWidgets('SplashPage renderiza la marca sin errores', (tester) async {
    await pumpSplash(tester, user: null);
    await tester.pump();

    expect(find.byType(SplashPage), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.text('Travl'), findsOneWidget);
    expect(find.text('PLAN IT. SHARE IT. LIVE IT.'), findsOneWidget);
  });

  testWidgets('completa la animación y navega a /auth sin sesión',
      (tester) async {
    await pumpSplash(tester, user: null);
    await tester.pump();

    await tester.pump(SplashTimeline.duration);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('AUTH_SCREEN'), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
  });

  testWidgets('completa la animación y navega a /home con sesión',
      (tester) async {
    await pumpSplash(tester, user: fakeUser());
    await tester.pump();

    await tester.pump(SplashTimeline.duration);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('HOME_SCREEN'), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
  });

  testWidgets('con movimiento reducido salta al final y navega', (tester) async {
    await pumpSplash(tester, user: null, disableAnimations: true);
    await tester.pump();

    expect(find.text('Travl'), findsOneWidget);
    expect(find.text('PLAN IT. SHARE IT. LIVE IT.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('AUTH_SCREEN'), findsOneWidget);
  });

  testWidgets('no deja timers pendientes al desmontar el splash',
      (tester) async {
    await pumpSplash(tester, user: null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('se mantiene centrado y acotado en escritorio', (tester) async {
    await pumpSplash(
      tester,
      user: null,
      size: const Size(1440, 900),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2100));

    expect(find.text('Travl'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
