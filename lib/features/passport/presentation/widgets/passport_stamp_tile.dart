import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/locale_provider.dart';
import '../../../../core/utils/country_flags.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/passport_stamp.dart';
import '../../domain/passport_stamp_labels.dart';
import '../painters/passport_stamp_painter.dart';
import '../passport_stamp_fonts.dart';
import 'country_flag.dart';

const _inkColors = <Color>[
  Color(0xFF9B2335),
  Color(0xFF1F4E79),
  Color(0xFF1F6B4A),
  Color(0xFF5B3A8C),
];

class PassportStampTile extends ConsumerWidget {
  final PassportStamp stamp;

  const PassportStampTile({super.key, required this.stamp});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ink = _inkColors[stampInkIndex(stamp.countryCode)];
    final rotation = stampRotationRadians(stamp.countryCode);
    final languageCode = ref.watch(effectiveLanguageCodeProvider);
    final labels = resolvePassportStampLabels(
      countryCode: stamp.countryCode,
      fallbackName: stamp.countryName,
      languageCode: languageCode,
    );

    return Transform.rotate(
      key: ValueKey('passport-stamp-rotation-${stamp.countryCode}'),
      angle: rotation,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          final flagSize = (side * 0.18).clamp(22.0, 40.0);
          final innerWidth = side * 0.70;

          return CustomPaint(
            painter: PassportStampPainter(ink: ink),
            child: Padding(
              padding: EdgeInsets.all(side * 0.14),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: innerWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CountryFlag(
                          countryCode: stamp.countryCode,
                          size: flagSize,
                          fallbackFill: ink.withValues(alpha: 0.10),
                          fallbackText: ink,
                        ),
                        SizedBox(height: side * 0.025),
                        _StampLine(
                          key: ValueKey(
                            'passport-native-name-${stamp.countryCode}',
                          ),
                          text: labels.nativeName,
                          maxLines: 2,
                          style: passportStampTextStyle(
                            color: ink,
                            fontWeight: FontWeight.w800,
                            fontSize: (side * 0.078).clamp(10.0, 15.0),
                            letterSpacing: 0.2,
                          ),
                        ),
                        if (labels.localizedName != null) ...[
                          SizedBox(height: side * 0.008),
                          _StampLine(
                            key: ValueKey(
                              'passport-localized-name-${stamp.countryCode}',
                            ),
                            text: labels.localizedName!,
                            maxLines: 1,
                            style: passportStampTextStyle(
                              color: ink.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w600,
                              fontSize: (side * 0.058).clamp(8.0, 12.0),
                            ),
                          ),
                        ],
                        if (labels.motto != null) ...[
                          SizedBox(height: side * 0.01),
                          _StampLine(
                            key: ValueKey(
                              'passport-motto-${stamp.countryCode}',
                            ),
                            text: labels.motto!,
                            maxLines: 2,
                            style: passportStampTextStyle(
                              color: ink.withValues(alpha: 0.82),
                              fontWeight: FontWeight.w500,
                              fontStyle: FontStyle.italic,
                              fontSize: (side * 0.048).clamp(7.0, 10.0),
                              height: 1.1,
                            ),
                          ),
                        ],
                        SizedBox(height: side * 0.012),
                        _StampLine(
                          key: ValueKey(
                            'passport-stamp-date-${stamp.countryCode}',
                          ),
                          text: AppDateUtils.formatMediumDate(
                            stamp.firstVisitDate,
                            languageCode,
                          ),
                          maxLines: 1,
                          style: passportStampTextStyle(
                            color: ink.withValues(alpha: 0.8),
                            fontSize: (side * 0.055).clamp(8.0, 11.0),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (stamp.hasMultipleVisits) ...[
                          SizedBox(height: side * 0.02),
                          Container(
                            key: ValueKey(
                              'passport-visit-count-${stamp.countryCode}',
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: ink, width: 1.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'x${stamp.visitCount}',
                              style: passportStampTextStyle(
                                color: ink,
                                fontWeight: FontWeight.w800,
                                fontSize: (side * 0.062).clamp(9.0, 12.0),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StampLine extends StatelessWidget {
  final String text;
  final int maxLines;
  final TextStyle style;

  const _StampLine({
    super.key,
    required this.text,
    required this.maxLines,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      textDirection: _textDirectionFor(text),
      style: style,
    );
  }
}

TextDirection _textDirectionFor(String text) {
  for (final rune in text.runes) {
    if (_isRtlRune(rune)) return TextDirection.rtl;
    if (_isLetterRune(rune)) return TextDirection.ltr;
  }
  return TextDirection.ltr;
}

bool _isRtlRune(int rune) {
  return (rune >= 0x0590 && rune <= 0x08FF) ||
      (rune >= 0xFB1D && rune <= 0xFDFF) ||
      (rune >= 0xFE70 && rune <= 0xFEFF);
}

bool _isLetterRune(int rune) {
  return (rune >= 0x0041 && rune <= 0x005A) ||
      (rune >= 0x0061 && rune <= 0x007A) ||
      (rune >= 0x00C0 && rune <= 0x02AF) ||
      rune >= 0x0370;
}
