import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/maps_launcher_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/maps_urls.dart';
import '../../domain/shared_itinerary.dart';

/// Read-only timeline used by the owner preview and the public share page.
class SharedItineraryView extends StatelessWidget {
  final SharedItinerary itinerary;
  final Widget? footer;

  const SharedItineraryView({
    super.key,
    required this.itinerary,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          itinerary.destination,
          style: AppTextStyles.h1.copyWith(fontSize: 32, letterSpacing: -0.5),
        ),
        const SizedBox(height: 4),
        Text(
          itinerary.name,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary(context),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 14,
              color: AppColors.textTertiary(context),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                AppDateUtils.formatDateRange(
                  itinerary.startDate,
                  itinerary.endDate,
                ),
                style: AppTextStyles.bodySmall,
              ),
            ),
            Text(
              '${itinerary.days.length} ${itinerary.days.length == 1 ? context.tr('trip_day') : context.tr('trip_days')}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (itinerary.days.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              context.tr('no_days_yet'),
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary(context),
              ),
              textAlign: TextAlign.center,
            ),
          )
        else
          ...itinerary.days.map((day) => _SharedDaySection(day: day)),
        if (footer != null) ...[
          const SizedBox(height: 16),
          footer!,
        ],
      ],
    );
  }
}

class _SharedDaySection extends StatelessWidget {
  final SharedDay day;

  const _SharedDaySection({required this.day});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MMM dd', Intl.getCurrentLocale())
        .format(day.date)
        .toUpperCase();
    final dayTitle =
        '${context.tr('day_label')} ${day.dayNumber}'.toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 24, 0, 8),
          child: Text(
            context.tr(
              'day_header',
              params: {'title': dayTitle, 'date': dateStr},
            ),
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textTertiary(context),
              letterSpacing: 1.2,
              fontSize: 11,
            ),
          ),
        ),
        if (day.activities.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              context.tr('no_activities_yet'),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textTertiary(context),
              ),
            ),
          )
        else
          ...day.activities.map(
            (activity) => _SharedActivityTile(activity: activity),
          ),
      ],
    );
  }
}

class _SharedActivityTile extends StatelessWidget {
  final SharedActivity activity;

  const _SharedActivityTile({required this.activity});

  @override
  Widget build(BuildContext context) {
    final showPlace = !activity.isTransport &&
        activity.locationName != null &&
        activity.locationName!.isNotEmpty;
    final showMap = !activity.isTransport &&
        MapsUrls.hasMapTarget(
          locationName: activity.locationName,
          latitude: activity.latitude,
          longitude: activity.longitude,
        );
    final showDescription = !activity.isTransport &&
        activity.description != null &&
        activity.description!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(activity.emoji, style: const TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(activity.title, style: AppTextStyles.bodyMedium),
                if (activity.time != null || showPlace)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      [
                        if (activity.time != null)
                          AppDateUtils.formatTime(activity.time!),
                        if (showPlace) activity.locationName,
                      ].join('  ·  '),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textTertiary(context),
                      ),
                    ),
                  ),
                if (showDescription)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      activity.description!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (showMap)
            IconButton(
              tooltip: context.tr('open_maps'),
              onPressed: () {
                MapsLauncherService.openMap(
                  context: context,
                  title: activity.title,
                  query: MapsUrls.resolveQuery(
                    locationName: activity.locationName,
                    latitude: activity.latitude,
                    longitude: activity.longitude,
                  ),
                  latitude: activity.latitude,
                  longitude: activity.longitude,
                );
              },
              icon: Icon(
                Icons.map_outlined,
                size: 18,
                color: AppColors.textTertiary(context),
              ),
            ),
        ],
      ),
    );
  }
}
