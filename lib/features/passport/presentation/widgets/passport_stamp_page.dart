import 'package:flutter/material.dart';

import '../../domain/passport_stamp.dart';
import 'passport_stamp_tile.dart';

class PassportStampPage extends StatelessWidget {
  final List<PassportStamp> stamps;
  final int pageNumber;
  final int pageCount;

  const PassportStampPage({
    super.key,
    required this.stamps,
    required this.pageNumber,
    required this.pageCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('passport-stamp-page-$pageNumber'),
      decoration: BoxDecoration(
        color: const Color(0xFFF4EBD8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD8C7A4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 12.0;
                final cell = [
                  (constraints.maxWidth - spacing) / 2,
                  (constraints.maxHeight - spacing) / 2,
                ].reduce((a, b) => a < b ? a : b);

                return Center(
                  child: SizedBox(
                    width: cell * 2 + spacing,
                    height: cell * 2 + spacing,
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 4,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: spacing,
                        crossAxisSpacing: spacing,
                      ),
                      itemBuilder: (context, index) {
                        if (index >= stamps.length) {
                          return const SizedBox.shrink();
                        }
                        return PassportStampTile(stamp: stamps[index]);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
          Text(
            '$pageNumber / $pageCount',
            style: const TextStyle(
              color: Color(0xFF7A6A4F),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
