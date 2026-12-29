import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';

class PassportCover extends ConsumerWidget {
  final int countryCount;
  final bool isEmpty;
  final bool isResolving;

  const PassportCover({
    super.key,
    required this.countryCount,
    required this.isEmpty,
    this.isResolving = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      key: const ValueKey('passport-cover'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF3B1F2B),
            Color(0xFF1C2433),
            Color(0xFF12151C),
          ],
        ),
        border: Border.all(color: const Color(0xFFC6A15B), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
        child: Column(
          children: [
            Text(
              ref.tr('passport_cover_kicker'),
              style: AppTextStyles.labelMedium.copyWith(
                color: const Color(0xFFC6A15B),
                letterSpacing: 3.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              ref.tr('passport_cover_title'),
              textAlign: TextAlign.center,
              style: AppTextStyles.h1.copyWith(
                color: const Color(0xFFF3E6C4),
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: 72,
              height: 1.4,
              color: const Color(0xFFC6A15B),
            ),
            const Spacer(),
            Text(
              '$countryCount',
              key: const ValueKey('passport-country-count'),
              style: const TextStyle(
                color: Color(0xFFF3E6C4),
                fontSize: 64,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              countryCount == 1
                  ? ref.tr('passport_country_visited')
                  : ref.tr('passport_countries_visited'),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: const Color(0xFFC6A15B),
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (isEmpty)
              Text(
                isResolving
                    ? ref.tr('passport_resolving_countries')
                    : ref.tr('passport_empty_description'),
                key: const ValueKey('passport-empty-state'),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: const Color(0xFFD9CBAA),
                  height: 1.4,
                ),
              )
            else
              Text(
                ref.tr('passport_swipe_hint'),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: const Color(0xFFD9CBAA),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
