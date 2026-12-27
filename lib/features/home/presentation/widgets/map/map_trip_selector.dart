import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:travl/features/trip/domain/entities/trip_entity.dart';

import '../../../../../core/localization/app_strings.dart';
import '../../../../../core/theme/app_colors.dart';

class MapTripSelector extends StatelessWidget {
  final List<TripEntity> trips;
  final Map<String, LatLng> points;
  final String? selectedTripId;
  final VoidCallback onAllSelected;
  final void Function(
    TripEntity trip,
    LatLng point,
  ) onTripSelected;

  const MapTripSelector({
    required this.trips,
    required this.points,
    required this.selectedTripId,
    required this.onAllSelected,
    required this.onTripSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          MapTripChip(
            label: context.tr('map_all'),
            icon: Icons.public_rounded,
            selected: selectedTripId == null,
            onTap: onAllSelected,
          ),
          const SizedBox(width: 8),
          ...trips.map(
            (trip) {
              final point = points[trip.id];

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: MapTripChip(
                  label: trip.destination,
                  icon: Icons.flight_takeoff_rounded,
                  selected: selectedTripId == trip.id,
                  enabled: point != null,
                  onTap: point == null
                      ? null
                      : () => onTripSelected(
                            trip,
                            point,
                          ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class MapTripChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  const MapTripChip({
    required this.label,
    required this.icon,
    required this.selected,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(25),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary
                : colorScheme.surface.withValues(
                    alpha: enabled ? 0.92 : 0.62,
                  ),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : colorScheme.onSurface.withValues(
                      alpha: 0.08,
                    ),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: selected ? 16 : 12,
                offset: const Offset(0, 4),
                color: Colors.black.withValues(
                  alpha: selected ? 0.18 : 0.10,
                ),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected
                    ? Colors.white
                    : colorScheme.onSurface.withValues(
                        alpha: enabled ? 0.72 : 0.35,
                      ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: selected
                      ? Colors.white
                      : colorScheme.onSurface.withValues(
                          alpha: enabled ? 0.9 : 0.4,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
