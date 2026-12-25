import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Pinta el paisaje nocturno, la ruta en forma de T y el avión.
///
/// La T, el avión y el sol se calcan del contorno de `assets/logo/logotravl.png`
/// para que la fase 6 encaje con el icono. Las montañas del splash son la
/// cordillera alpina del storyboard: tres capas de picos angulosos.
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
  static const Color _moon = Color(0xFFD5E7F2);
  static const Color _farMountain = Color(0xFF2A5574);
  static const Color _midMountain = Color(0xFF0C243C);
  static const Color _nearMountain = Color(0xFF050D18);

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

    final center = Offset(size.width * 0.50, size.height * 0.42);
    final radius = size.shortestSide * (0.18 + 0.46 * opacity);
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        radius,
        [
          _halo.withValues(alpha: 0.38 * opacity),
          const Color(0xFF0B4C78).withValues(alpha: 0.20 * opacity),
          _navy.withValues(alpha: 0),
        ],
        const [0.0, 0.45, 1.0],
      );
    canvas.drawRect(Offset.zero & size, paint);
  }

  void _paintMoon(Canvas canvas, Size size) {
    final t = mountainsT.clamp(0.0, 1.0);
    final center = Offset(size.width * 0.20, size.height * 0.175);
    final radius = size.shortestSide * 0.046 * (0.78 + 0.22 * t);

    canvas.drawCircle(
      center,
      radius * 1.8,
      Paint()
        ..color = _moon.withValues(alpha: 0.14 * t)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = _moon.withValues(alpha: 0.88 * t),
    );
  }

  void _paintMountains(Canvas canvas, Size size) {
    final t = mountainsT.clamp(0.0, 1.0);
    final rise = (1 - t) * size.height * 0.05;

    canvas.save();
    canvas.translate(0, rise);

    _paintBacklight(canvas, size, t);

    // Cordillera lejana, azul grisácea, con picos desiguales.
    _drawRange(
      canvas,
      size,
      color: _farMountain.withValues(alpha: 0.95 * t),
      points: const [
        Offset(0.00, 0.60),
        Offset(0.08, 0.545),
        Offset(0.13, 0.575),
        Offset(0.22, 0.50),
        Offset(0.30, 0.545),
        Offset(0.38, 0.475),
        Offset(0.47, 0.52),
        Offset(0.55, 0.45),
        Offset(0.62, 0.50),
        Offset(0.71, 0.455),
        Offset(0.80, 0.51),
        Offset(0.89, 0.47),
        Offset(1.00, 0.53),
        Offset(1.00, 1.00),
        Offset(0.00, 1.00),
      ],
    );

    // Pico central oscuro detrás de la T, con aristas y cumbres definidas.
    _drawRange(
      canvas,
      size,
      color: _midMountain.withValues(alpha: t),
      points: const [
        Offset(0.00, 0.68),
        Offset(0.09, 0.625),
        Offset(0.17, 0.66),
        Offset(0.26, 0.585),
        Offset(0.34, 0.63),
        Offset(0.43, 0.545),
        Offset(0.51, 0.59),
        Offset(0.575, 0.455),
        Offset(0.63, 0.555),
        Offset(0.71, 0.51),
        Offset(0.79, 0.565),
        Offset(0.88, 0.52),
        Offset(1.00, 0.575),
        Offset(1.00, 1.00),
        Offset(0.00, 1.00),
      ],
    );

    // Ladera oscura de primer plano, con crestas y no un zigzag regular.
    _drawRange(
      canvas,
      size,
      color: _nearMountain.withValues(alpha: t),
      points: const [
        Offset(0.00, 0.76),
        Offset(0.12, 0.715),
        Offset(0.22, 0.75),
        Offset(0.34, 0.695),
        Offset(0.46, 0.735),
        Offset(0.58, 0.68),
        Offset(0.70, 0.72),
        Offset(0.82, 0.675),
        Offset(0.92, 0.71),
        Offset(1.00, 0.69),
        Offset(1.00, 1.00),
        Offset(0.00, 1.00),
      ],
    );

    canvas.restore();
  }

  void _paintBacklight(Canvas canvas, Size size, double t) {
    final peak = Offset(size.width * 0.575, size.height * 0.50);
    canvas.drawCircle(
      peak,
      size.shortestSide * 0.34,
      Paint()
        ..color = const Color(0xFF2AF0E0).withValues(alpha: 0.26 * t)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42),
    );
    canvas.drawCircle(
      Offset(size.width * 0.42, size.height * 0.52),
      size.shortestSide * 0.22,
      Paint()
        ..color = const Color(0xFF1AA7C9).withValues(alpha: 0.16 * t)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    );
  }

  void _drawRange(
    Canvas canvas,
    Size size, {
    required Color color,
    required List<Offset> points,
  }) {
    final path = Path()
      ..moveTo(points.first.dx * size.width, points.first.dy * size.height);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx * size.width, points[i].dy * size.height);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color..isAntiAlias = true);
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
      Offset(0.40, 0.20),
      Offset(0.55, 0.09),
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

  /// Coloca el icono del logo en la escena vertical del splash.
  ///
  /// La escala es uniforme para no deformar la T calcada. El origen deja
  /// margen al avión y sitio debajo para el nombre.
  _LogoMap _map(Size size) => _LogoMap(size);

  Path _filledT(Size size) {
    final map = _map(size);
    final path = Path();
    final points = _logoTPoints;
    final first = map(points.first);
    path.moveTo(first.dx, first.dy);
    for (var i = 1; i < points.length; i++) {
      final point = map(points[i]);
      path.lineTo(point.dx, point.dy);
    }
    path.close();
    return path;
  }

  Path _routeCenterline(Size size) {
    final map = _map(size);
    final start = map(const Offset(0.370, 0.860));
    final stem = map(const Offset(0.368, 0.520));
    final joint = map(const Offset(0.40, 0.40));
    final tip = map(const Offset(0.708, 0.314));
    return Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(stem.dx, stem.dy)
      ..cubicTo(
        joint.dx,
        joint.dy,
        map(const Offset(0.52, 0.345)).dx,
        map(const Offset(0.52, 0.345)).dy,
        tip.dx,
        tip.dy,
      );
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
      ..color = const Color(0xFFB8FFFF).withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.028
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawPath(drawn, glowPaint);

    final bounds = _filledT(size).getBounds();
    canvas.save();
    if (t < 0.62) {
      final rise = Curves.easeOutCubic.transform((t / 0.62).clamp(0.0, 1.0));
      final top = bounds.bottom - bounds.height * rise;
      canvas.clipRect(Rect.fromLTRB(0, top, size.width, size.height));
    } else {
      final sweep =
          Curves.easeInOutCubic.transform(((t - 0.62) / 0.38).clamp(0.0, 1.0));
      final left = bounds.left;
      final right = bounds.left + bounds.width * (0.42 + 0.58 * sweep);
      canvas.clipRect(Rect.fromLTRB(left - 8, 0, right, size.height));
    }
    canvas.drawPath(
      _filledT(size),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.98)
        ..isAntiAlias = true,
    );
    canvas.restore();

    if (tip != null && t < 1) {
      canvas.drawCircle(
        tip.position,
        size.shortestSide * 0.012,
        Paint()
          ..color = Colors.white
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        tip.position,
        size.shortestSide * 0.005,
        Paint()..color = Colors.white,
      );
    }
  }

  void _paintPlane(Canvas canvas, Size size) {
    final t = planeT.clamp(0.0, 1.0);
    final map = _map(size);
    final plane = _planePath(map);
    final bounds = plane.getBounds();
    final end = bounds.center;

    // Recorre el trazo superior y termina en la pose del icono,
    // con el morro unos 30° hacia la esquina superior derecha.
    final start = map(const Offset(0.50, 0.30));
    final travel = Curves.easeInOutCubic.transform(t);
    final position = Offset.lerp(start, end, travel)!;
    final delta = position - end;

    canvas.save();
    canvas.translate(delta.dx, delta.dy);

    final glow = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawPath(plane, glow);
    canvas.drawPath(
      plane,
      Paint()
        ..color = Colors.white
        ..isAntiAlias = true,
    );
    canvas.restore();
  }

  Path _planePath(_LogoMap map) {
    final path = Path();
    Offset nudged(Offset logo) =>
        map(Offset(logo.dx - 0.016, logo.dy + 0.006));
    final first = nudged(_logoPlanePoints.first);
    path.moveTo(first.dx, first.dy);
    for (var i = 1; i < _logoPlanePoints.length; i++) {
      final point = nudged(_logoPlanePoints[i]);
      path.lineTo(point.dx, point.dy);
    }
    path.close();
    return path;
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

class _LogoMap {
  _LogoMap(Size size)
      : scale = size.width * 0.96,
        origin = Offset(
          size.width * 0.015,
          size.height * 0.168,
        );

  final double scale;
  final Offset origin;

  /// El icono mide 824×843, casi cuadrado. Se usa la misma escala en ambos ejes.
  static const double _iconAspect = 843 / 824;

  Offset call(Offset logo) {
    return Offset(
      origin.dx + logo.dx * scale,
      origin.dy + logo.dy * scale * _iconAspect,
    );
  }
}

/// Contorno de la T extraído de `assets/logo/logotravl.png`.
/// Coordenadas normalizadas al recorte del icono (824×843).
/// La punta derecha se cierra en un vértice fino, donde se apoya el avión.
const List<Offset> _logoTPoints = <Offset>[
  Offset(0.1068, 0.5255),
  Offset(0.1080, 0.5136),
  Offset(0.1104, 0.5006),
  Offset(0.1177, 0.4769),
  Offset(0.1262, 0.4591),
  Offset(0.1396, 0.4389),
  Offset(0.1650, 0.4128),
  Offset(0.1772, 0.4033),
  Offset(0.2002, 0.3891),
  Offset(0.2269, 0.3772),
  Offset(0.2718, 0.3630),
  Offset(0.2985, 0.3571),
  Offset(0.3204, 0.3535),
  Offset(0.3422, 0.3488),
  Offset(0.3641, 0.3464),
  Offset(0.3883, 0.3416),
  Offset(0.4235, 0.3381),
  Offset(0.4721, 0.3321),
  Offset(0.5049, 0.3286),
  Offset(0.5388, 0.3250),
  Offset(0.5740, 0.3215),
  Offset(0.5995, 0.3191),
  Offset(0.6371, 0.3155),
  Offset(0.6626, 0.3132),
  Offset(0.6772, 0.3120),
  Offset(0.6869, 0.3096),
  Offset(0.7120, 0.3160),
  Offset(0.6881, 0.3185),
  Offset(0.6699, 0.3227),
  Offset(0.6420, 0.3345),
  Offset(0.6141, 0.3464),
  Offset(0.5910, 0.3571),
  Offset(0.5425, 0.3832),
  Offset(0.5182, 0.4009),
  Offset(0.4891, 0.4294),
  Offset(0.4745, 0.4496),
  Offset(0.4624, 0.4733),
  Offset(0.4551, 0.4947),
  Offset(0.4515, 0.5125),
  Offset(0.4490, 0.5314),
  Offset(0.4490, 0.7912),
  Offset(0.4223, 0.8173),
  Offset(0.3738, 0.8541),
  Offset(0.3337, 0.8802),
  Offset(0.2913, 0.9039),
  Offset(0.2925, 0.7200),
  Offset(0.2937, 0.6062),
  Offset(0.2961, 0.5896),
  Offset(0.2998, 0.5623),
  Offset(0.3046, 0.5445),
  Offset(0.3119, 0.5243),
  Offset(0.3228, 0.5030),
  Offset(0.3350, 0.4840),
  Offset(0.3532, 0.4614),
  Offset(0.3738, 0.4401),
  Offset(0.4005, 0.4176),
  Offset(0.4248, 0.3998),
  Offset(0.4442, 0.3879),
  Offset(0.4223, 0.3915),
  Offset(0.4053, 0.3950),
  Offset(0.3896, 0.3974),
  Offset(0.3738, 0.4009),
  Offset(0.3495, 0.4069),
  Offset(0.3313, 0.4116),
  Offset(0.3143, 0.4164),
  Offset(0.2888, 0.4247),
  Offset(0.2694, 0.4318),
  Offset(0.2549, 0.4377),
  Offset(0.2221, 0.4531),
  Offset(0.2027, 0.4638),
  Offset(0.1711, 0.4852),
  Offset(0.1553, 0.4982),
  Offset(0.1189, 0.5338),
  Offset(0.1092, 0.5457),
  Offset(0.1068, 0.5445),
  Offset(0.1068, 0.5267),
];

/// Contorno del avión del mismo icono, ya inclinado hacia arriba.
const List<Offset> _logoPlanePoints = <Offset>[
  Offset(0.6687, 0.2847),
  Offset(0.6833, 0.2823),
  Offset(0.7015, 0.2906),
  Offset(0.7536, 0.2657),
  Offset(0.7221, 0.2301),
  Offset(0.6954, 0.1981),
  Offset(0.6942, 0.1898),
  Offset(0.7051, 0.1827),
  Offset(0.7160, 0.1827),
  Offset(0.7464, 0.2040),
  Offset(0.7718, 0.2135),
  Offset(0.7888, 0.2313),
  Offset(0.8046, 0.2337),
  Offset(0.8544, 0.2100),
  Offset(0.8714, 0.2076),
  Offset(0.8799, 0.2112),
  Offset(0.8859, 0.2195),
  Offset(0.8847, 0.2301),
  Offset(0.8677, 0.2444),
  Offset(0.8216, 0.2657),
  Offset(0.8155, 0.2716),
  Offset(0.8143, 0.2871),
  Offset(0.8192, 0.3072),
  Offset(0.8119, 0.3286),
  Offset(0.8046, 0.3701),
  Offset(0.7949, 0.3832),
  Offset(0.7864, 0.3784),
  Offset(0.7791, 0.3405),
  Offset(0.7731, 0.3072),
  Offset(0.7682, 0.2883),
  Offset(0.7051, 0.3096),
  Offset(0.7051, 0.3405),
  Offset(0.7002, 0.3416),
  Offset(0.7002, 0.3001),
  Offset(0.6760, 0.2989),
  Offset(0.6699, 0.2918),
];
