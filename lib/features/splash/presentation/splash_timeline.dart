import 'package:flutter/animation.dart';

/// Tiempos de la secuencia cinematográfica del splash (~2,8 s).
class SplashTimeline {
  SplashTimeline._();

  static const Duration duration = Duration(milliseconds: 2800);
  static const Duration reducedMotionDuration = Duration(milliseconds: 520);

  static const double backgroundStart = 0.00;
  static const double backgroundEnd = 0.18;

  static const double mountainsStart = 0.12;
  static const double mountainsEnd = 0.36;

  static const double routeStart = 0.32;
  static const double routeEnd = 0.56;

  static const double planeStart = 0.56;
  static const double planeEnd = 0.74;

  static const double titlesStart = 0.68;
  static const double titlesEnd = 0.82;

  static const double iconStart = 0.80;
  static const double iconEnd = 0.93;

  static const double exitStart = 0.93;
  static const double exitEnd = 1.00;

  static double interval(
    double t,
    double start,
    double end, {
    Curve curve = Curves.easeOutCubic,
  }) {
    if (t <= start) return 0;
    if (t >= end) return 1;
    return curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));
  }
}
