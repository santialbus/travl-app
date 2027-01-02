import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/share_link.dart';
import '../../domain/shared_itinerary.dart';
import '../providers/share_provider.dart';

class SavedItinerariesSection extends ConsumerStatefulWidget {
  final List<SavedItinerary> items;

  const SavedItinerariesSection({super.key, required this.items});

  @override
  ConsumerState<SavedItinerariesSection> createState() =>
      _SavedItinerariesSectionState();
}

class _SavedItinerariesSectionState
    extends ConsumerState<SavedItinerariesSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    return Padding(
      key: const Key('section-shared'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.bookmark_outline,
                    size: 16,
                    color: AppColors.textTertiary(context),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ref.tr('shared_section'),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textTertiary(context),
                      letterSpacing: 1.2,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.textTertiary(context)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${widget.items.length}',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textTertiary(context),
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const Spacer(),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: AppColors.textTertiary(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: _expanded
                ? Column(
                    children: widget.items
                        .map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: _SavedItineraryCard(item: item),
                          ),
                        )
                        .toList(),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _SavedItineraryCard extends ConsumerWidget {
  final SavedItinerary item;

  const _SavedItineraryCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = item.startDate != null && item.endDate != null
        ? '${DateFormat('MMM dd', Intl.getCurrentLocale()).format(item.startDate!)} → ${DateFormat('MMM dd, yyyy', Intl.getCurrentLocale()).format(item.endDate!)}'
        : null;

    return Material(
      color: AppColors.card(context),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.go(ShareLink.pathFor(item.shareId)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: item.available
                          ? AppColors.primary.withValues(alpha: 0.15)
                          : AppColors.textTertiary(context)
                              .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      item.available
                          ? ref.tr('shared_section')
                          : ref.tr('share_unavailable'),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: item.available
                            ? AppColors.primary
                            : AppColors.textTertiary(context),
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    key: Key('saved-remove-${item.shareId}'),
                    tooltip: ref.tr('share_remove_saved'),
                    onPressed: () async {
                      await ref
                          .read(shareControllerProvider.notifier)
                          .removeSaved(item.shareId);
                    },
                    icon: Icon(
                      Icons.close,
                      size: 18,
                      color: AppColors.textTertiary(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                item.available
                    ? item.destination
                    : ref.tr('share_unavailable'),
                style: AppTextStyles.h3.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 4),
              Text(
                item.available ? item.name : ref.tr('share_not_found'),
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary(context),
                ),
              ),
              if (dates != null && item.available) ...[
                const SizedBox(height: 12),
                Text(
                  dates,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ],
              if (!item.available) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () async {
                    await ref
                        .read(shareControllerProvider.notifier)
                        .removeSaved(item.shareId);
                  },
                  child: Text(ref.tr('share_remove_saved')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
