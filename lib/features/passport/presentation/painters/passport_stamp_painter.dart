import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Draws a circular passport-ink stamp border. No image assets.
class PassportStampPainter extends CustomPainter {
  final Color ink;

  const PassportStampPainter({required this.ink});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 3;

    final outer = Paint()
      ..color = ink.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;
    final inner = Paint()
      ..color = ink.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final wash = Paint()..color = ink.withValues(alpha: 0.06);

    canvas.drawCircle(center, radius, wash);
    canvas.drawCircle(center, radius, outer);
    canvas.drawCircle(center, radius - 7, inner);

    final tickPaint = Paint()
      ..color = ink.withValues(alpha: 0.7)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    const ticks = 28;
    for (var i = 0; i < ticks; i++) {
      final angle = (i / ticks) * math.pi * 2;
      final outerPoint = Offset(
        center.dx + math.cos(angle) * (radius - 1.5),
        center.dy + math.sin(angle) * (radius - 1.5),
      );
      final innerPoint = Offset(
        center.dx + math.cos(angle) * (radius - 6),
        center.dy + math.sin(angle) * (radius - 6),
      );
      canvas.drawLine(innerPoint, outerPoint, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant PassportStampPainter oldDelegate) {
    return oldDelegate.ink != ink;
  }
}
