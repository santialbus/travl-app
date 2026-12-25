import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Pinta el paisaje nocturno, la ruta en forma de T y el avión.
class SplashScenePainter extends CustomPainter {
  SplashScenePainter({
    required this.backgroundT,
    required this.mountainsT,
    required this.routeT,
    required this.planeT,
    required this.starsT,
    this.fillBackground = true,
  });

  final double backgroundT;
  final double mountainsT;
  final double routeT;
  final double planeT;
  final double starsT;
  final bool fillBackground;

  static const Color _navy = Color(0xFF030814);
  static const Color _halo = Color(0xFF1EC8D4);
  static const Color _moon = Color(0xFFD7F6FF);
  static const Color _farMountain = Color(0xFF0A1C33);
  static const Color _midMountain = Color(0xFF071525);
  static const Color _nearMountain = Color(0xFF040C18);

  @override
  void paint(Canvas canvas, Size size) {
    if (fillBackground) {
      canvas.drawRect(Offset.zero & size, Paint()..color = _navy);
      _paintHalo(canvas, size);
    }
    if (starsT > 0) {
      _paintStars(canvas, size);
    }
    if (mountainsT > 0) {
      _paintMountains(canvas, size);
      _paintMoon(canvas, size);
    }
    if (routeT > 0) {
      _paintRoute(canvas, size);
    }
    if (planeT > 0) {
      _paintPlane(canvas, size);
    }
  }

  void _paintHalo(Canvas canvas, Size size) {
    final opacity = backgroundT.clamp(0.0, 1.0);
    if (opacity <= 0) return;

    final center = Offset(size.width * 0.50, size.height * 0.46);
    final radius = size.shortestSide * (0.18 + 0.42 * opacity);
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        radius,
        [
          _halo.withValues(alpha: 0.42 * opacity),
          const Color(0xFF0B4C78).withValues(alpha: 0.22 * opacity),
          _navy.withValues(alpha: 0),
        ],
        const [0.0, 0.45, 1.0],
      );
    canvas.drawRect(Offset.zero & size, paint);
  }

  void _paintMoon(Canvas canvas, Size size) {
    final t = mountainsT.clamp(0.0, 1.0);
    final center = Offset(size.width * 0.22, size.height * 0.18);
    final radius = size.shortestSide * 0.048 * (0.72 + 0.28 * t);

    canvas.drawCircle(
      center,
      radius * 2.1,
      Paint()
        ..color = _moon.withValues(alpha: 0.16 * t)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = _moon.withValues(alpha: 0.92 * t),
    );
  }

  void _paintMountains(Canvas canvas, Size size) {
    final t = mountainsT.clamp(0.0, 1.0);
    final rise = (1 - t) * size.height * 0.06;

    canvas.save();
    canvas.translate(0, rise);

    _paintBacklight(canvas, size, t);

    _drawRange(
      canvas,
      size,
      color: _farMountain.withValues(alpha: 0.95 * t),
      points: const [
        Offset(0.00, 0.68),
        Offset(0.14, 0.60),
        Offset(0.28, 0.64),
        Offset(0.46, 0.52),
        Offset(0.62, 0.60),
        Offset(0.78, 0.55),
        Offset(1.00, 0.63),
        Offset(1.00, 1.00),
        Offset(0.00, 1.00),
      ],
    );
    _drawRange(
      canvas,
      size,
      color: _midMountain.withValues(alpha: t),
      points: const [
        Offset(0.00, 0.76),
        Offset(0.16, 0.68),
        Offset(0.32, 0.73),
        Offset(0.50, 0.61),
        Offset(0.68, 0.70),
        Offset(0.84, 0.64),
        Offset(1.00, 0.72),
        Offset(1.00, 1.00),
        Offset(0.00, 1.00),
      ],
    );
    _drawRange(
      canvas,
      size,
      color: _nearMountain.withValues(alpha: t),
      points: const [
        Offset(0.00, 0.86),
        Offset(0.18, 0.79),
        Offset(0.36, 0.84),
        Offset(0.54, 0.74),
        Offset(0.74, 0.82),
        Offset(1.00, 0.78),
        Offset(1.00, 1.00),
        Offset(0.00, 1.00),
      ],
    );

    canvas.restore();
  }

  void _paintBacklight(Canvas canvas, Size size, double t) {
    final glowCenter = Offset(size.width * 0.58, size.height * 0.58);
    canvas.drawCircle(
      glowCenter,
      size.shortestSide * 0.28,
      Paint()
        ..color = const Color(0xFF2AF0E0).withValues(alpha: 0.28 * t)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 36),
    );
    canvas.drawCircle(
      Offset(size.width * 0.40, size.height * 0.60),
      size.shortestSide * 0.18,
      Paint()
        ..color = const Color(0xFF1AA7C9).withValues(alpha: 0.18 * t)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
    );
  }

  void _drawRange(
    Canvas canvas,
    Size size, {
    required Color color,
    required List<Offset> points,
  }) {
    Offset p(Offset point) =>
        Offset(point.dx * size.width, point.dy * size.height);

    final path = Path()..moveTo(p(points.first).dx, p(points.first).dy);
    for (var i = 1; i < points.length - 2; i++) {
      final current = p(points[i]);
      final next = p(points[i + 1]);
      final mid = Offset(
        (current.dx + next.dx) / 2,
        (current.dy + next.dy) / 2,
      );
      path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
    }
    final lastRidge = p(points[points.length - 3]);
    path.lineTo(lastRidge.dx, lastRidge.dy);
    path.lineTo(p(points[points.length - 2]).dx, p(points[points.length - 2]).dy);
    path.lineTo(p(points.last).dx, p(points.last).dy);
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _paintStars(Canvas canvas, Size size) {
    const stars = <Offset>[
      Offset(0.12, 0.10),
      Offset(0.30, 0.08),
      Offset(0.48, 0.12),
      Offset(0.70, 0.07),
      Offset(0.84, 0.14),
      Offset(0.18, 0.24),
      Offset(0.76, 0.22),
      Offset(0.90, 0.30),
      Offset(0.08, 0.34),
      Offset(0.62, 0.16),
    ];

    for (var i = 0; i < stars.length; i++) {
      final twinkle =
          0.45 + 0.55 * (0.5 + 0.5 * math.sin((starsT * 8) + i * 1.3));
      final opacity = (starsT * twinkle).clamp(0.0, 1.0);
      final radius = (i.isEven ? 1.3 : 0.9) * (size.shortestSide / 390);
      canvas.drawCircle(
        Offset(stars[i].dx * size.width, stars[i].dy * size.height),
        radius,
        Paint()..color = Colors.white.withValues(alpha: 0.55 * opacity),
      );
    }
  }

  Path _routeCenterline(Size size) {
    Offset p(double x, double y) => Offset(x * size.width, y * size.height);
    return Path()
      ..moveTo(p(0.455, 0.78).dx, p(0.455, 0.78).dy)
      ..lineTo(p(0.455, 0.48).dx, p(0.455, 0.48).dy)
      ..cubicTo(
        p(0.455, 0.39).dx,
        p(0.455, 0.39).dy,
        p(0.54, 0.345).dx,
        p(0.54, 0.345).dy,
        p(0.80, 0.318).dx,
        p(0.80, 0.318).dy,
      );
  }

  Path _planeFlightPath(Size size) {
    Offset p(double x, double y) => Offset(x * size.width, y * size.height);
    return Path()
      ..moveTo(p(0.52, 0.338).dx, p(0.52, 0.338).dy)
      ..cubicTo(
        p(0.62, 0.328).dx,
        p(0.62, 0.328).dy,
        p(0.72, 0.318).dx,
        p(0.72, 0.318).dy,
        p(0.84, 0.292).dx,
        p(0.84, 0.292).dy,
      );
  }

  Path _filledT(Size size) {
    Offset p(double x, double y) => Offset(x * size.width, y * size.height);
    final path = Path()
      ..moveTo(p(0.398, 0.785).dx, p(0.398, 0.785).dy)
      ..lineTo(p(0.398, 0.500).dx, p(0.398, 0.500).dy)
      ..cubicTo(
        p(0.398, 0.448).dx,
        p(0.398, 0.448).dy,
        p(0.34, 0.442).dx,
        p(0.34, 0.442).dy,
        p(0.268, 0.430).dx,
        p(0.268, 0.430).dy,
      )
      ..cubicTo(
        p(0.214, 0.420).dx,
        p(0.214, 0.420).dy,
        p(0.214, 0.392).dx,
        p(0.214, 0.392).dy,
        p(0.268, 0.378).dx,
        p(0.268, 0.378).dy,
      )
      ..cubicTo(
        p(0.36, 0.348).dx,
        p(0.36, 0.348).dy,
        p(0.52, 0.328).dx,
        p(0.52, 0.328).dy,
        p(0.74, 0.312).dx,
        p(0.74, 0.312).dy,
      )
      ..quadraticBezierTo(
        p(0.80, 0.308).dx,
        p(0.80, 0.308).dy,
        p(0.775, 0.332).dx,
        p(0.775, 0.332).dy,
      )
      ..cubicTo(
        p(0.62, 0.352).dx,
        p(0.62, 0.352).dy,
        p(0.545, 0.392).dx,
        p(0.545, 0.392).dy,
        p(0.522, 0.455).dx,
        p(0.522, 0.455).dy,
      )
      ..lineTo(p(0.522, 0.785).dx, p(0.522, 0.785).dy)
      ..close();
    return path;
  }

  void _paintRoute(Canvas canvas, Size size) {
    final t = routeT.clamp(0.0, 1.0);
    final centerline = _routeCenterline(size);
    final metrics = centerline.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final metric = metrics.first;
    final drawnLength = metric.length * t;
    final drawn = metric.extractPath(0, drawnLength);
    final tip = metric.getTangentForOffset(drawnLength);

    final glowPaint = Paint()
      ..color = const Color(0xFFB8FFFF).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawPath(drawn, glowPaint);

    // Revela la T de abajo hacia arriba y luego hacia la derecha,
    // siguiendo el trazo de la ruta.
    canvas.save();
    if (t < 0.58) {
      final rise = Curves.easeOutCubic.transform((t / 0.58).clamp(0.0, 1.0));
      final top = size.height * (0.80 - 0.34 * rise);
      canvas.clipRect(Rect.fromLTRB(0, top, size.width, size.height));
    } else {
      final sweep =
          Curves.easeInOutCubic.transform(((t - 0.58) / 0.42).clamp(0.0, 1.0));
      canvas.clipRect(
        Rect.fromLTRB(0, 0, size.width * (0.50 + 0.50 * sweep), size.height),
      );
    }
    canvas.drawPath(
      _filledT(size),
      Paint()..color = Colors.white.withValues(alpha: 0.96),
    );
    canvas.restore();

    if (tip != null && t < 1) {
      canvas.drawCircle(
        tip.position,
        size.shortestSide * 0.018,
        Paint()
          ..color = Colors.white
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(
        tip.position,
        size.shortestSide * 0.008,
        Paint()..color = Colors.white,
      );
    }
  }

  void _paintPlane(Canvas canvas, Size size) {
    final t = planeT.clamp(0.0, 1.0);
    final path = _planeFlightPath(size);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final metric = metrics.first;
    final tangent = metric.getTangentForOffset(metric.length * t);
    if (tangent == null) return;

    final scale = 2.55 * (size.shortestSide / 390);
    canvas.save();
    canvas.translate(tangent.position.dx, tangent.position.dy);
    // El storyboard deja el avión con el morro hacia arriba al llegar.
    canvas.rotate(tangent.angle - 0.18 - 0.42 * t);
    canvas.scale(scale);

    final plane = _airplanePath();
    canvas.drawPath(
      plane,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(plane, Paint()..color = Colors.white);
    canvas.restore();
  }

  Path _airplanePath() {
    return Path()
      ..moveTo(16, 0)
      ..lineTo(5, -2.4)
      ..lineTo(-1, -11)
      ..lineTo(-5.2, -11)
      ..lineTo(-3.4, -2.6)
      ..lineTo(-13, -2.2)
      ..lineTo(-16.5, -6.4)
      ..lineTo(-18.4, -6.4)
      ..lineTo(-16.2, 0)
      ..lineTo(-18.4, 6.4)
      ..lineTo(-16.5, 6.4)
      ..lineTo(-13, 2.2)
      ..lineTo(-3.4, 2.6)
      ..lineTo(-5.2, 11)
      ..lineTo(-1, 11)
      ..lineTo(5, 2.4)
      ..close();
  }

  @override
  bool shouldRepaint(covariant SplashScenePainter oldDelegate) {
    return oldDelegate.backgroundT != backgroundT ||
        oldDelegate.mountainsT != mountainsT ||
        oldDelegate.routeT != routeT ||
        oldDelegate.planeT != planeT ||
        oldDelegate.starsT != starsT ||
        oldDelegate.fillBackground != fillBackground;
  }
}
