import 'package:flutter/material.dart';

/// Icono de Travl recortado desde `assets/logo/logotravl.png`.
///
/// El PNG original (1024×1536) incluye márgenes negros; este widget
/// encuadra el cuadrado redondeado del icono para el morph final.
class TravlLogoIcon extends StatelessWidget {
  const TravlLogoIcon({
    super.key,
    required this.size,
  });

  final double size;

  static const String assetPath = 'assets/logo/logotravl.png';

  // Bounding box del icono dentro del PNG, medido sobre píxeles no negros.
  static const double _imageWidth = 1024;
  static const double _imageHeight = 1536;
  static const double _iconLeft = 96;
  static const double _iconTop = 323;
  static const double _iconWidth = 824;
  static const double _iconHeight = 843;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.22;
    final scale = size / _iconWidth;
    final displayedWidth = _imageWidth * scale;
    final displayedHeight = _imageHeight * scale;
    final dx = -_iconLeft * scale;
    // Centramos el recorte vertical porque el bbox es casi cuadrado.
    final dy = -_iconTop * scale - ((_iconHeight - _iconWidth) * scale) / 2;

    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2EE6D6).withValues(alpha: 0.28),
              blurRadius: size * 0.18,
              spreadRadius: size * 0.01,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: displayedWidth,
            maxWidth: displayedWidth,
            minHeight: displayedHeight,
            maxHeight: displayedHeight,
            child: Transform.translate(
              offset: Offset(dx, dy),
              child: Image.asset(
                assetPath,
                width: displayedWidth,
                height: displayedHeight,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
