import 'package:flutter/material.dart';

import '../../../../core/utils/country_flags.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/passport_stamp.dart';
import '../painters/passport_stamp_painter.dart';
import 'country_flag.dart';

const _inkColors = <Color>[
  Color(0xFF9B2335),
  Color(0xFF1F4E79),
  Color(0xFF1F6B4A),
  Color(0xFF5B3A8C),
];

class PassportStampTile extends StatelessWidget {
  final PassportStamp stamp;

  const PassportStampTile({super.key, required this.stamp});

  @override
  Widget build(BuildContext context) {
    final ink = _inkColors[stampInkIndex(stamp.countryCode)];
    final rotation = stampRotationRadians(stamp.countryCode);

    return Transform.rotate(
      angle: rotation,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          final flagSize = (side * 0.22).clamp(28.0, 46.0);
          return CustomPaint(
            painter: PassportStampPainter(ink: ink),
            child: Padding(
              padding: EdgeInsets.all(side * 0.12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CountryFlag(
                    countryCode: stamp.countryCode,
                    size: flagSize,
                    fallbackFill: ink.withValues(alpha: 0.10),
                    fallbackText: ink,
                  ),
                  SizedBox(height: side * 0.03),
                  Text(
                    stamp.countryName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: (side * 0.075).clamp(10.0, 14.0),
                      letterSpacing: 0.6,
                    ),
                  ),
                  SizedBox(height: side * 0.012),
                  Text(
                    stamp.city,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ink.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                      fontSize: (side * 0.08).clamp(11.0, 15.0),
                    ),
                  ),
                  SizedBox(height: side * 0.01),
                  Text(
                    AppDateUtils.formatDate(stamp.firstVisitDate),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ink.withValues(alpha: 0.8),
                      fontSize: (side * 0.065).clamp(9.0, 12.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (stamp.hasMultipleVisits) ...[
                    SizedBox(height: side * 0.025),
                    Container(
                      key: ValueKey('passport-visit-count-${stamp.countryCode}'),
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
                          fontSize: (side * 0.07).clamp(10.0, 13.0),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
