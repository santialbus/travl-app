import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_constants.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../share/domain/share_link.dart';
import 'splash_timeline.dart';
import 'widgets/splash_scene_painter.dart';
import 'widgets/travl_logo_icon.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({
    super.key,
    this.animationDuration,
    this.reducedMotionDuration,
  });

  final Duration? animationDuration;
  final Duration? reducedMotionDuration;

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with SingleTickerProviderStateMixin {
  static const Color _background = Color(0xFF030814);
  static const Color _tagline = Color(0xFF3EE0D4);

  late final AnimationController _controller;
  bool _configured = false;
  bool _reduceMotion = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration ?? SplashTimeline.duration,
    )..addStatusListener(_onAnimationStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(TravlLogoIcon.assetPath), context);

    if (_configured) return;
    _configured = true;

    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _controller.duration =
          widget.reducedMotionDuration ?? SplashTimeline.reducedMotionDuration;
    } else if (widget.animationDuration != null) {
      _controller.duration = widget.animationDuration;
    }

    _controller.forward();
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _navigateWhenReady();
    }
  }

  Future<void> _navigateWhenReady() async {
    if (_navigated) return;
    _navigated = true;

    var isLoggedIn = false;
    try {
      final user = await ref.read(authStateProvider.future);
      isLoggedIn = user != null;
    } catch (_) {
      isLoggedIn = false;
    }

    if (!mounted) return;

    final sharePath = ShareLink.deepLinkPath(
      matchedLocation: GoRouterState.of(context).uri.path,
    );
    if (sharePath != null) {
      context.go(sharePath);
      return;
    }

    context.go(isLoggedIn ? RouteConstants.home : RouteConstants.auth);
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Mantiene viva la suscripción al estado de sesión durante el splash.
    ref.watch(authStateProvider);

    return Scaffold(
      backgroundColor: _background,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final rawT = _controller.value;
          final sceneT = _reduceMotion ? 1.0 : rawT;

          final backgroundT = SplashTimeline.interval(
            sceneT,
            SplashTimeline.backgroundStart,
            SplashTimeline.backgroundEnd,
          );
          final mountainsT = SplashTimeline.interval(
            sceneT,
            SplashTimeline.mountainsStart,
            SplashTimeline.mountainsEnd,
          );
          final routeT = SplashTimeline.interval(
            sceneT,
            SplashTimeline.routeStart,
            SplashTimeline.routeEnd,
            curve: Curves.easeInOutCubic,
          );
          final planeT = SplashTimeline.interval(
            sceneT,
            SplashTimeline.planeStart,
            SplashTimeline.planeEnd,
            curve: Curves.easeInOutCubic,
          );
          final titlesT = SplashTimeline.interval(
            sceneT,
            SplashTimeline.titlesStart,
            SplashTimeline.titlesEnd,
          );
          final iconT = SplashTimeline.interval(
            sceneT,
            SplashTimeline.iconStart,
            SplashTimeline.iconEnd,
            curve: Curves.easeInOutCubic,
          );
          final exitT = _reduceMotion
              ? SplashTimeline.interval(
                  rawT,
                  0.72,
                  1.0,
                  curve: Curves.easeIn,
                )
              : SplashTimeline.interval(
                  rawT,
                  SplashTimeline.exitStart,
                  SplashTimeline.exitEnd,
                  curve: Curves.easeIn,
                );

          return Opacity(
            opacity: (1 - exitT).clamp(0.0, 1.0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return _SplashComposition(
                  constraints: constraints,
                  backgroundT: backgroundT,
                  mountainsT: mountainsT,
                  routeT: routeT,
                  planeT: planeT,
                  starsT: titlesT,
                  titlesT: titlesT,
                  iconT: iconT,
                  progressT: iconT,
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _SplashComposition extends StatelessWidget {
  const _SplashComposition({
    required this.constraints,
    required this.backgroundT,
    required this.mountainsT,
    required this.routeT,
    required this.planeT,
    required this.starsT,
    required this.titlesT,
    required this.iconT,
    required this.progressT,
  });

  final BoxConstraints constraints;
  final double backgroundT;
  final double mountainsT;
  final double routeT;
  final double planeT;
  final double starsT;
  final double titlesT;
  final double iconT;
  final double progressT;

  @override
  Widget build(BuildContext context) {
    final maxWidth = constraints.maxWidth;
    final maxHeight = constraints.maxHeight;
    final shortest = maxWidth < maxHeight ? maxWidth : maxHeight;
    final sceneWidth = maxWidth.clamp(0.0, 520.0);
    final sceneHeight = maxHeight;
    final iconSize = (shortest * 0.28).clamp(96.0, 148.0);
    final titleSize = (shortest * 0.105).clamp(36.0, 52.0);
    final taglineSize = (shortest * 0.028).clamp(10.0, 13.0);

    return ColoredBox(
      color: const Color(0xFF030814),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: SplashScenePainter(
              backgroundT: backgroundT,
              mountainsT: 0,
              routeT: 0,
              planeT: 0,
              starsT: 0,
            ),
          ),
          Center(
            child: SizedBox(
              width: sceneWidth,
              height: sceneHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: (1 - iconT).clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: 1 - 0.46 * iconT,
                        alignment: const Alignment(0, -0.08),
                        child: CustomPaint(
                          painter: SplashScenePainter(
                            backgroundT: backgroundT,
                            mountainsT: mountainsT,
                            routeT: routeT,
                            planeT: planeT,
                            starsT: starsT,
                            fillBackground: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(0, -0.28),
                    child: Opacity(
                      opacity: iconT.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: 0.84 + 0.16 * iconT,
                        child: TravlLogoIcon(size: iconSize),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment(0, 0.47 - 0.42 * iconT),
                    child: Opacity(
                      opacity: titlesT.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, 16 * (1 - titlesT)),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Travl',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: titleSize,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                                height: 1,
                              ),
                            ),
                            SizedBox(height: titleSize * 0.28),
                            Text(
                              'PLAN IT. SHARE IT. LIVE IT.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _SplashPageState._tagline
                                    .withValues(alpha: 0.95),
                                fontSize: taglineSize,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 2.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(0, 0.86),
                    child: Opacity(
                      opacity: progressT.clamp(0.0, 1.0),
                      child: _GlowProgressBar(
                        width: (sceneWidth * 0.28).clamp(88.0, 140.0),
                        progress: progressT,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowProgressBar extends StatelessWidget {
  const _GlowProgressBar({
    required this.width,
    required this.progress,
  });

  final double width;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 10,
      child: CustomPaint(
        painter: _GlowProgressPainter(progress: progress),
      ),
    );
  }
}

class _GlowProgressPainter extends CustomPainter {
  _GlowProgressPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromLTRBR(
      0,
      size.height * 0.35,
      size.width,
      size.height * 0.65,
      const Radius.circular(99),
    );
    canvas.drawRRect(
      track,
      Paint()..color = const Color(0xFF123044),
    );

    final fillWidth = size.width * progress.clamp(0.0, 1.0);
    if (fillWidth <= 0) return;

    final fill = RRect.fromLTRBR(
      0,
      size.height * 0.35,
      fillWidth,
      size.height * 0.65,
      const Radius.circular(99),
    );
    canvas.drawRRect(
      fill,
      Paint()
        ..color = const Color(0xFF3EE0D4).withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawRRect(
      fill,
      Paint()..color = const Color(0xFF7AFFF4),
    );
  }

  @override
  bool shouldRepaint(covariant _GlowProgressPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
