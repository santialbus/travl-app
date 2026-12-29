import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/locale_provider.dart';
import '../../../../core/utils/country_flags.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/passport_stamp.dart';
import '../../domain/passport_stamp_copy.dart';
import '../painters/passport_stamp_painter.dart';
import 'country_flag.dart';

const _inkColors = <Color>[
  Color(0xFF9B2335),
  Color(0xFF1F4E79),
  Color(0xFF1F6B4A),
  Color(0xFF5B3A8C),
];

/// Fonts that cover native country names on Flutter web and desktop.
const passportStampFontFallbacks = <String>[
  'Noto Sans',
  'Noto Sans JP',
  'Noto Sans KR',
  'Noto Sans SC',
  'Noto Sans TC',
  'Noto Sans Arabic',
  'Noto Naskh Arabic',
  'Noto Sans Hebrew',
  'Noto Sans Devanagari',
  'Noto Sans Bengali',
  'Noto Sans Tamil',
  'Noto Sans Thai',
  'Noto Sans Georgian',
  'Noto Sans Armenian',
  'Noto Sans Ethiopic',
  'Noto Sans Khmer',
  'Noto Sans Lao',
  'Noto Sans Myanmar',
  'Noto Sans Sinhala',
];

class PassportStampTile extends ConsumerWidget {
  final PassportStamp stamp;

  const PassportStampTile({super.key, required this.stamp});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ink = _inkColors[stampInkIndex(stamp.countryCode)];
    final rotation = stampRotationRadians(stamp.countryCode);
    final languageCode = ref.watch(effectiveLanguageCodeProvider);
    final copy = resolvePassportStampCopy(
      countryCode: stamp.countryCode,
      fallbackName: stamp.fallbackName,
      languageCode: languageCode,
    );

    return Transform.rotate(
      angle: rotation,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          final flagSize = (side * 0.20).clamp(24.0, 42.0);
          final nativeSize = (side * 0.078).clamp(10.0, 15.0);
          final localizedSize = (side * 0.058).clamp(8.0, 12.0);
          final mottoSize = (side * 0.048).clamp(7.0, 10.0);
          final dateSize = (side * 0.055).clamp(8.0, 11.0);

          return CustomPaint(
            painter: PassportStampPainter(ink: ink),
            child: Padding(
              padding: EdgeInsets.all(side * 0.13),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: side * 0.70,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CountryFlag(
                        countryCode: stamp.countryCode,
                        size: flagSize,
                        fallbackFill: ink.withValues(alpha: 0.10),
                        fallbackText: ink,
                      ),
                      SizedBox(height: side * 0.025),
                      Text(
                        copy.nativeName,
                        key: ValueKey(
                          'passport-stamp-native-${stamp.countryCode}',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w800,
                          fontSize: nativeSize,
                          height: 1.05,
                          fontFamilyFallback: passportStampFontFallbacks,
                        ),
                      ),
                      if (copy.localizedName != null) ...[
                        SizedBox(height: side * 0.01),
                        Text(
                          copy.localizedName!,
                          key: ValueKey(
                            'passport-stamp-localized-${stamp.countryCode}',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ink.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                            fontSize: localizedSize,
                            height: 1.05,
                            fontFamilyFallback: passportStampFontFallbacks,
                          ),
                        ),
                      ],
                      if (copy.motto != null) ...[
                        SizedBox(height: side * 0.012),
                        Text(
                          copy.motto!,
                          key: ValueKey(
                            'passport-stamp-motto-${stamp.countryCode}',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ink.withValues(alpha: 0.85),
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                            fontSize: mottoSize,
                            height: 1.1,
                            fontFamilyFallback: passportStampFontFallbacks,
                          ),
                        ),
                      ],
                      SizedBox(height: side * 0.012),
                      Text(
                        AppDateUtils.formatDate(stamp.firstVisitDate),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ink.withValues(alpha: 0.8),
                          fontSize: dateSize,
                          fontWeight: FontWeight.w500,
                          fontFamilyFallback: passportStampFontFallbacks,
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
                            style: TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w800,
                              fontSize: (side * 0.065).clamp(9.0, 12.0),
                            ),
                          ),
                        ),
                      ],
                    ],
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
