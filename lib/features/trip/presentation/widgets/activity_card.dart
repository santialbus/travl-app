import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:travl/features/trip/presentation/providers/permissions_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/maps_launcher_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/flight_tracker_urls.dart';
import '../../../../core/utils/maps_urls.dart';
import '../../domain/entities/activity_entity.dart';
import '../providers/activities_provider.dart';
import 'add_activity_bottom_sheet.dart';

class ActivityCard extends ConsumerWidget {
  final ActivityEntity activity;
  final String tripId;
  final String dayId;
  final String userId;
  final bool isReadOnly;
  final VoidCallback? onTap;

  const ActivityCard({
    super.key,
    required this.activity,
    required this.tripId,
    required this.dayId,
    required this.userId,
    this.isReadOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color =
        AppColors.getActivityColor(context.tr(activity.type.translationKey));

    final member = ref.watch(currentMemberProvider(tripId));
    final isOwner = activity.createdBy == userId;
    final canManage = !isReadOnly &&
        ((member?.isHost ?? false) || (member?.isCoHost ?? false) || isOwner);

    return Dismissible(
      key: Key(activity.id),
      // Ahora ambas direcciones activas
      direction:
          canManage ? DismissDirection.horizontal : DismissDirection.none,

      // Fondo swipe izquierda → borrar
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        color: AppColors.primary.withValues(alpha: 0.15),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.edit_outlined, color: AppColors.primary, size: 20),
            const SizedBox(height: 4),
            Text(
              context.tr('edit'),
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),

      // Fondo swipe derecha → editar
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.error.withValues(alpha: 0.15),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_outline, color: AppColors.error, size: 20),
            const SizedBox(height: 4),
            Text(
              context.tr('delete'),
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.error,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),

      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Swipe derecha → editar (no dismiss real, abre sheet)
          _showEditSheet(context, ref);
          return false; // No elimina el widget
        } else {
          // Swipe izquierda → confirmar borrado
          return await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: AppColors.surface(context),
              title: Text(context.tr('delete_activity_q'),
                  style: AppTextStyles.h4),
              content: Text(
                activity.title,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary(context),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(context.tr('cancel')),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    context.tr('delete'),
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          );
        }
      },

      onDismissed: (_) {
        ref
            .read(activityControllerProvider.notifier)
            .deleteActivity(activity.id);
      },

      child: InkWell(
        onTap: onTap ?? () => _showDetailModal(context, ref),
        // Long press → modal de detalle
        onLongPress: () => _showDetailModal(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji icon
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    activity.emoji,
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: activity.isCompleted
                            ? AppColors.textTertiary(context)
                            : AppColors.textPrimary(context),
                        decoration: activity.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (_hasSecondaryInfo())
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (activity.time != null ||
                                activity.locationName != null)
                              Row(
                                children: [
                                  if (activity.time != null) ...[
                                    Text(
                                      AppDateUtils.formatTime(activity.time!),
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: AppColors.textTertiary(context),
                                      ),
                                    ),
                                    if (activity.locationName != null)
                                      Text(
                                        '  ·  ',
                                        style:
                                            AppTextStyles.labelSmall.copyWith(
                                          color:
                                              AppColors.textTertiary(context),
                                        ),
                                      ),
                                  ],
                                  if (activity.locationName != null)
                                    Expanded(
                                      child: Text(
                                        activity.locationName!,
                                        style:
                                            AppTextStyles.labelSmall.copyWith(
                                          color:
                                              AppColors.textTertiary(context),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                              ),
                            if (_getSecondaryLabel() != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  _getSecondaryLabel()!,
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.textTertiary(context),
                                    fontStyle: FontStyle.italic,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Right actions
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (MapsUrls.hasMapTarget(
                    mapsUrl: activity.mapsUrl,
                    locationName: activity.locationName,
                    latitude: activity.latitude,
                    longitude: activity.longitude,
                  ))
                    GestureDetector(
                      onTap: () => _openMaps(context),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.map_outlined,
                          size: 18,
                          color: AppColors.textTertiary(context),
                        ),
                      ),
                    ),

                  if (activity.type == ActivityType.flight &&
                      activity.flightNumber != null)
                    GestureDetector(
                      onTap: () => _showFlightTrackerOptions(context),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.radar,
                          size: 18,
                          color: AppColors.flightColor,
                        ),
                      ),
                    ),

                  if (activity.type == ActivityType.transport &&
                      activity.trainNumber != null)
                    GestureDetector(
                      onTap: () => _openTrainTracker(context),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.train,
                          size: 18,
                          color: AppColors.transportColor,
                        ),
                      ),
                    ),

                  const SizedBox(width: 4),

                  if (canManage)
                    IconButton(
                      key: Key('activity-delete-${activity.id}'),
                      tooltip: context.tr('delete'),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      icon: Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: AppColors.textTertiary(context),
                      ),
                      onPressed: () => _deleteWithConfirmation(context, ref),
                    ),

                  // Complete toggle
                  GestureDetector(
                    onTap: canManage
                        ? () {
                            HapticFeedback.lightImpact();
                            ref
                                .read(activityControllerProvider.notifier)
                                .toggleCompletion(
                                    activity.id, !activity.isCompleted);
                          }
                        : null,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: activity.isCompleted
                              ? color
                              : AppColors.textTertiary(context)
                                  .withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                        color: activity.isCompleted
                            ? color.withValues(alpha: 0.2)
                            : Colors.transparent,
                      ),
                      child: activity.isCompleted
                          ? Icon(Icons.check, size: 13, color: color)
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _hasSecondaryInfo() {
    return activity.time != null ||
        activity.locationName != null ||
        activity.flightNumber != null ||
        activity.trainNumber != null ||
        activity.bookingReference != null ||
        (activity.description != null && activity.description!.isNotEmpty);
  }

  String? _getSecondaryLabel() {
    if (activity.type == ActivityType.flight && activity.flightNumber != null) {
      return '✈️ ${activity.flightNumber}';
    }
    if (activity.type == ActivityType.transport &&
        activity.trainNumber != null) {
      return '🚆 ${activity.trainNumber}';
    }
    if (activity.type == ActivityType.hotel &&
        activity.bookingReference != null) {
      return '🏨 ${activity.bookingReference}';
    }
    if (activity.description != null && activity.description!.isNotEmpty) {
      return '📝 ${activity.description}';
    }
    return null;
  }

  // ─── DETAIL MODAL (long press) ────────────────────────────────────────────

  void _showDetailModal(BuildContext context, WidgetRef ref) {
    final member = ref.read(currentMemberProvider(tripId));
    final isOwner = activity.createdBy == userId;
    final canManage = !isReadOnly &&
        ((member?.isHost ?? false) || (member?.isCoHost ?? false) || isOwner);
    final color =
        AppColors.getActivityColor(context.tr(activity.type.translationKey));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textTertiary(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Header: emoji + título + tipo
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(activity.emoji,
                        style: const TextStyle(fontSize: 26)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(activity.title, style: AppTextStyles.h3),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          context
                              .tr(activity.type.translationKey)
                              .toUpperCase(),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: color,
                            letterSpacing: 1,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Divider
            Divider(color: AppColors.borderColor(context), height: 1),

            const SizedBox(height: 20),

            // Info rows
            if (activity.time != null)
              _DetailRow(
                context: context,
                icon: Icons.access_time,
                label: context.tr('activity_time'),
                value: AppDateUtils.formatTime(activity.time!),
              ),

            if (activity.locationName != null)
              _DetailRow(
                context: context,
                icon: Icons.location_on_outlined,
                label: context.tr('activity_location'),
                value: activity.locationName!,
                onTap: MapsUrls.hasMapTarget(
                  mapsUrl: activity.mapsUrl,
                  locationName: activity.locationName,
                  latitude: activity.latitude,
                  longitude: activity.longitude,
                )
                    ? () {
                        Navigator.pop(context);
                        _openMaps(context);
                      }
                    : null,
              ),

            if (activity.flightNumber != null)
              _DetailRow(
                context: context,
                icon: Icons.flight,
                label: context.tr('activity_flight'),
                value: activity.flightNumber!,
                onTap: () {
                  Navigator.pop(context);
                  _showFlightTrackerOptions(context);
                },
              ),

            if (activity.trainNumber != null)
              _DetailRow(
                context: context,
                icon: Icons.train,
                label: context.tr('activity_train'),
                value:
                    '${activity.transportCompany != null ? '${activity.transportCompany} · ' : ''}${activity.trainNumber}',
                onTap: () {
                  Navigator.pop(context);
                  _openTrainTracker(context);
                },
              ),

            if (activity.bookingReference != null)
              _DetailRow(
                context: context,
                icon: Icons.confirmation_number_outlined,
                label: context.tr('activity_reference'),
                value: activity.bookingReference!,
              ),

            if (activity.description != null &&
                activity.description!.isNotEmpty)
              _DetailRow(
                context: context,
                icon: Icons.notes,
                label: context.tr('activity_notes'),
                value: activity.description!,
                multiline: true,
              ),

            const SizedBox(height: 24),

            // Botones de acción
            if (canManage) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showEditSheet(context, ref);
                      },
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: Text(context.tr('edit')),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: AppColors.borderColor(context)),
                        foregroundColor: AppColors.textPrimary(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        Navigator.pop(context);
                        ref
                            .read(activityControllerProvider.notifier)
                            .toggleCompletion(
                                activity.id, !activity.isCompleted);
                      },
                      icon: Icon(
                        activity.isCompleted ? Icons.refresh : Icons.check,
                        size: 16,
                      ),
                      label: Text(activity.isCompleted
                          ? context.tr('reopen')
                          : context.tr('complete')),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: activity.isCompleted
                            ? AppColors.textTertiary(context)
                            : color,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _deleteWithConfirmation(context, ref);
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: Text(context.tr('delete')),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _deleteWithConfirmation(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface(dialogContext),
        title: Text(
          dialogContext.tr('delete_activity_q'),
          style: AppTextStyles.h4,
        ),
        content: Text(
          activity.title,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary(dialogContext),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              dialogContext.tr('delete'),
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref
          .read(activityControllerProvider.notifier)
          .deleteActivity(activity.id);
    }
  }

  // ─── EDIT SHEET ──────────────────────────────────────────────────────────

  void _showEditSheet(BuildContext context, WidgetRef ref) {
    final member = ref.read(currentMemberProvider(tripId));
    final isOwner = activity.createdBy == userId;
    final canManage = !isReadOnly &&
        ((member?.isHost ?? false) || (member?.isCoHost ?? false) || isOwner);
    if (!canManage) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => AddActivityBottomSheet(
        tripId: tripId,
        dayId: dayId,
        userId: userId,
        activityToEdit: activity,
      ),
    );
  }

  // ─── MAPS / TRACKERS ─────────────────────────────────────────────────────

  Future<void> _openMaps(BuildContext context) async {
    final query = MapsUrls.resolveQuery(
      mapsUrl: activity.mapsUrl,
      locationName: activity.locationName,
      latitude: activity.latitude,
      longitude: activity.longitude,
    );
    await MapsLauncherService.openMap(
      context: context,
      title: activity.title,
      query: query.isNotEmpty ? query : activity.title,
      latitude: activity.latitude,
      longitude: activity.longitude,
    );
  }

  void _showFlightTrackerOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textTertiary(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('${context.tr('track_flight')} ${activity.flightNumber}',
                style: AppTextStyles.h3),
            const SizedBox(height: 20),
            _TrackerOption(
              emoji: '📡',
              name: 'FlightRadar24',
              description: context.tr('flight_tracker_real_time'),
              onTap: () {
                Navigator.pop(context);
                _openUrl(FlightTrackerUrls.flightRadar24(activity.flightNumber!));
              },
            ),
            const SizedBox(height: 12),
            _TrackerOption(
              emoji: '✈️',
              name: 'FlightAware',
              description: context.tr('flight_tracker_status'),
              onTap: () {
                Navigator.pop(context);
                _openUrl(FlightTrackerUrls.flightAware(activity.flightNumber!));
              },
            ),
            const SizedBox(height: 12),
            _TrackerOption(
              emoji: '🔍',
              name: 'Google Flights',
              description: context.tr('flight_tracker_google'),
              onTap: () {
                Navigator.pop(context);
                _openUrl(FlightTrackerUrls.googleFlights(activity.flightNumber!));
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _openTrainTracker(BuildContext context) async {
    final company = activity.transportCompany?.toLowerCase() ?? '';
    String url;
    if (company.contains('renfe')) {
      url =
          'https://www.renfe.com/es/es/viajar/informacion-al-viajero/estado-del-tren';
    } else if (company.contains('ouigo')) {
      url = 'https://www.ouigo.com/es/informacion-viaje';
    } else {
      url =
          'https://www.thetrainline.com/train-times/${activity.trainNumber ?? ''}';
    }
    await _openUrl(url);
  }

  Future<void> _openUrl(String url) async {
    String finalUrl = url;
    if (!url.startsWith('http')) finalUrl = 'https://$url';
    final uri = Uri.parse(finalUrl);
    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
  }
}

// ─── DETAIL ROW ──────────────────────────────────────────────────────────────

class _DetailRow extends StatelessWidget {
  final BuildContext context;
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool multiline;

  const _DetailRow({
    required this.context,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
    this.multiline = false,
  });

  @override
  Widget build(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Row(
          crossAxisAlignment:
              multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: AppColors.textTertiary(context),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textTertiary(context),
                      fontSize: 10,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary(context),
                    ),
                    maxLines: multiline ? null : 1,
                    overflow: multiline ? null : TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.arrow_forward_ios,
                size: 12,
                color: AppColors.textTertiary(context),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── TRACKER OPTION ──────────────────────────────────────────────────────────

class _TrackerOption extends StatelessWidget {
  final String emoji;
  final String name;
  final String description;
  final VoidCallback onTap;

  const _TrackerOption({
    required this.emoji,
    required this.name,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.card(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppTextStyles.bodyMedium),
                  Text(
                    description,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textTertiary(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: AppColors.textTertiary(context),
            ),
          ],
        ),
      ),
    );
  }
}
