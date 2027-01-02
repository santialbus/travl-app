import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:native_liquid_glass/native_liquid_glass.dart';
import 'package:travl/features/notifications/presentation/pages/notifications_page.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../../features/share/domain/share_link.dart';
import '../../features/share/presentation/pages/public_share_page.dart';
import '../../features/share/presentation/pages/share_preview_page.dart';
import '../../features/trip/presentation/pages/create_trip_page.dart';
import '../../features/trip/presentation/pages/qr_scanner_page.dart';
import '../../features/trip/presentation/pages/trip_dashboard_page.dart';
import '../constants/route_constants.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _GoRouterAuthRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    observers: [
      LiquidGlassNavigatorObserver(),
    ],
    initialLocation: RouteConstants.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;
      final isSplash = location == RouteConstants.splash;
      final isAuth = location == RouteConstants.auth;
      final isPublicShare = location.startsWith('/share/');
      final shareDeepLink = ShareLink.deepLinkPath(
        matchedLocation: location,
      );

      if (auth.isLoading && !auth.hasError) {
        return null;
      }

      // Stale permission-denied must not keep the previous user and bounce
      // /auth back to /home. A later successful sign-in emits a user again.
      final user = auth.hasError ? null : auth.valueOrNull;
      final isLoggedIn = user != null;

      // Public itinerary links stay reachable with or without a session.
      if (isPublicShare) {
        return null;
      }

      // Hash deep links can land on splash; keep the shared itinerary.
      if (isSplash && shareDeepLink != null) {
        return shareDeepLink;
      }

      if (!isLoggedIn) {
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
        pageBuilder: (context, state) => const MaterialPage(
          child: SplashPage(),
        ),
      ),
      GoRoute(
        path: RouteConstants.auth,
        pageBuilder: (context, state) => const MaterialPage(
          child: AuthPage(),
        ),
      ),
      GoRoute(
        path: RouteConstants.home,
        pageBuilder: (context, state) => const MaterialPage(
          child: HomePage(),
        ),
      ),
      GoRoute(
        path: RouteConstants.createTrip,
        pageBuilder: (context, state) => MaterialPage(
          child: const CreateTripPage(),
          fullscreenDialog: true,
        ),
      ),
      GoRoute(
        path: RouteConstants.tripDashboard,
        pageBuilder: (context, state) {
          final tripId = state.pathParameters['tripId']!;
          final isReadOnly = state.uri.queryParameters['readOnly'] == 'true';
          return MaterialPage(
            child: TripDashboardPage(tripId: tripId, isReadOnly: isReadOnly),
          );
        },
      ),
      GoRoute(
        path: RouteConstants.sharePreview,
        pageBuilder: (context, state) {
          final tripId = state.pathParameters['tripId']!;
          return MaterialPage(
            child: SharePreviewPage(tripId: tripId),
          );
        },
      ),
      GoRoute(
        path: RouteConstants.shareItinerary,
        pageBuilder: (context, state) {
          final shareId = state.pathParameters['shareId']!;
          return MaterialPage(
            child: PublicSharePage(shareId: shareId),
          );
        },
      ),
      GoRoute(
        path: RouteConstants.qrScanner,
        pageBuilder: (context, state) {
          final userId = _resolveUserId(state, ref);

          return MaterialPage(
            fullscreenDialog: true,
            child: userId == null
                ? const _MissingRouteUserPage()
                : QrScannerPage(userId: userId),
          );
        },
      ),
      GoRoute(
        path: RouteConstants.notifications,
        pageBuilder: (context, state) {
          final userId = _resolveUserId(state, ref);

          return MaterialPage(
            child: userId == null
                ? const _MissingRouteUserPage()
                : NotificationsPage(userId: userId),
          );
        },
      ),
    ],
  );
});

String? _resolveUserId(GoRouterState state, Ref ref) {
  final extra = state.extra;
  if (extra is String && extra.isNotEmpty) {
    return extra;
  }

  return ref.read(authStateProvider).valueOrNull?.id ??
      ref.read(currentUserProvider).valueOrNull?.id;
}

class _GoRouterAuthRefresh extends ChangeNotifier {
  _GoRouterAuthRefresh(Ref ref) {
    _subscription = ref.listen<AsyncValue<UserEntity?>>(
      authStateProvider,
      (_, __) => notifyListeners(),
    );
  }

  late final ProviderSubscription<AsyncValue<UserEntity?>> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

class _MissingRouteUserPage extends StatelessWidget {
  const _MissingRouteUserPage();

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        context.go(RouteConstants.home);
      }
    });

    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
