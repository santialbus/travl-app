import 'package:flutter/material.dart';

import '../../../../core/utils/country_code.dart';
import '../../../../core/utils/country_flags.dart';

/// Flag emoji from the ISO country code, with a drawn two-letter fallback.
///
/// The fallback sits underneath the emoji so a missing or still-loading emoji
/// font (common on Flutter web) still shows a readable country mark.
class CountryFlag extends StatelessWidget {
  final String countryCode;
  final double size;
  final Color fallbackFill;
  final Color fallbackText;

  const CountryFlag({
    super.key,
    required this.countryCode,
    this.size = 36,
    this.fallbackFill = const Color(0x33FFFFFF),
    this.fallbackText = const Color(0xFF1A1A1A),
  });

  @override
  Widget build(BuildContext context) {
    final code = normalizeCountryCode(countryCode) ?? countryCode.toUpperCase();
    final emoji = flagEmojiForCountryCode(code);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _FlagFallbackPainter(
              code: code.length >= 2 ? code.substring(0, 2) : code,
              fill: fallbackFill,
              textColor: fallbackText,
            ),
          ),
          if (emoji != null)
            Text(
              emoji,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: size * 0.72,
                height: 1,
                fontFamilyFallback: const [
                  'Noto Color Emoji',
                  'Apple Color Emoji',
                  'Segoe UI Emoji',
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FlagFallbackPainter extends CustomPainter {
  final String code;
  final Color fill;
  final Color textColor;

  _FlagFallbackPainter({
    required this.code,
    required this.fill,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    canvas.drawCircle(center, radius, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius - 0.8,
      Paint()
        ..color = textColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final builder = TextPainter(
      text: TextSpan(
        text: code,
        style: TextStyle(
          color: textColor,
          fontSize: size.shortestSide * 0.34,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    builder.paint(
      canvas,
      Offset(
        (size.width - builder.width) / 2,
        (size.height - builder.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _FlagFallbackPainter oldDelegate) {
    return oldDelegate.code != code ||
        oldDelegate.fill != fill ||
        oldDelegate.textColor != textColor;
  }
}
