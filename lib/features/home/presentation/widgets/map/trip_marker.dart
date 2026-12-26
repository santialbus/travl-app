import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:travl/features/trip/domain/entities/trip_entity.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/date_utils.dart';

class TripMarker extends StatelessWidget {
  final TripEntity trip;
  final bool isSelected;

  const TripMarker({
    required this.trip,
    required this.isSelected,
  });

  Color _markerColor() {
    final now = DateTime.now();

    if (AppDateUtils.isTripOngoing(trip.startDate, trip.endDate, now)) {
      return AppColors.primary;
    }

    if (AppDateUtils.isTripUpcoming(trip.startDate, now)) {
      return AppColors.success;
    }

    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    final markerColor = _markerColor();

    if (!isSelected) {
      return Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: markerColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: 4,
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 8,
                color: Colors.black.withValues(alpha: 0.22),
              ),
            ],
          ),
          child: const Icon(
            Icons.flight_rounded,
            size: 10,
            color: Colors.white,
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: markerColor,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                blurRadius: 14,
                offset: const Offset(0, 5),
                color: Colors.black.withValues(alpha: 0.20),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.flight_rounded,
                size: 15,
                color: Colors.white,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  trip.destination,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        CustomPaint(
          size: const Size(16, 8),
          painter: MarkerPointerPainter(
            color: markerColor,
          ),
        ),
        Container(
          width: 13,
          height: 13,
          decoration: BoxDecoration(
            color: markerColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: 3,
            ),
          ),
        ),
      ],
    );
  }
}

class MarkerPointerPainter extends CustomPainter {
  final Color color;

  MarkerPointerPainter({
    required this.color,
  });

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      path,
      ui.Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(
    covariant MarkerPointerPainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}
