import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:travl/core/providers/geocoding_provider.dart';
import 'package:travl/features/trip/domain/entities/trip_entity.dart';

import '../../../../../core/localization/app_strings.dart';
import 'map_chrome.dart';
import 'map_trip_selector.dart';
import 'trip_marker.dart';
import 'trip_preview_card.dart';

class GeocodedMap extends ConsumerWidget {
  final List<TripEntity> trips;
  final MapController mapController;
  final String? selectedTripId;
  final TripEntity? selectedTrip;
  final bool hasInitialFit;
  final VoidCallback onInitialFitDone;
  final void Function(TripEntity trip, LatLng point) onTripSelected;
  final void Function(TripEntity trip) onMarkerTap;
  final VoidCallback onAllSelected;
  final VoidCallback onClosePreview;
  final void Function(TripEntity trip) onViewTrip;

  const GeocodedMap({
    required this.trips,
    required this.mapController,
    required this.selectedTripId,
    required this.selectedTrip,
    required this.hasInitialFit,
    required this.onInitialFitDone,
    required this.onTripSelected,
    required this.onMarkerTap,
    required this.onAllSelected,
    required this.onClosePreview,
    required this.onViewTrip,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = <String, LatLng>{};
    var loadingCount = 0;

    for (final trip in trips) {
      final result = ref.watch(
        geocodingProvider(trip.destination),
      );

      result.when(
        data: (geo) {
          if (geo != null) {
            points[trip.id] = LatLng(
              geo.latitude,
              geo.longitude,
            );
          }
        },
        loading: () => loadingCount++,
        error: (_, __) {},
      );
    }

    if (!hasInitialFit && points.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;

        if (points.length == 1) {
          mapController.move(
            points.values.first,
            8.0,
          );
        } else {
          mapController.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(
                points.values.toList(),
              ),
              padding: const EdgeInsets.fromLTRB(
                70,
                140,
                70,
                150,
              ),
            ),
          );
        }

        onInitialFitDone();
      });
    }

    final markers = <Marker>[];

    for (final trip in trips) {
      final point = points[trip.id];

      if (point == null) continue;

      markers.add(
        Marker(
          point: point,
          width: trip.id == selectedTripId ? 190 : 52,
          height: trip.id == selectedTripId ? 92 : 52,
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onMarkerTap(trip),
            child: TripMarker(
              trip: trip,
              isSelected: selectedTripId == trip.id,
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: const LatLng(
                40.4168,
                -3.7038,
              ),
              initialZoom: 3.0,
              minZoom: 2.0,
              maxZoom: 18.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.travl.app',
              ),
              MarkerLayer(
                markers: markers,
              ),
            ],
          ),
        ),

        // Header
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: FloatingMapHeader(
            title: context.tr('map_title'),
            subtitle: trips.length == 1
                ? '1 ${context.tr('destination')}'
                : '${trips.length} ${context.tr('destinations')}',
          ),
        ),

        // Geocoding loading
        if (loadingCount > 0)
          Positioned(
            top: 90,
            left: 16,
            child: MapLoadingPill(
              text: context.tr('loading_destinations'),
            ),
          ),

        // Center / fit button
        Positioned(
          right: 16,
          bottom: selectedTrip != null ? 215 : 92,
          child: FloatingMapButton(
            icon: Icons.my_location_rounded,
            onPressed: () {
              if (points.isEmpty) return;

              if (points.length == 1) {
                mapController.move(
                  points.values.first,
                  8.0,
                );
              } else {
                mapController.fitCamera(
                  CameraFit.bounds(
                    bounds: LatLngBounds.fromPoints(
                      points.values.toList(),
                    ),
                    padding: const EdgeInsets.fromLTRB(
                      70,
                      140,
                      70,
                      150,
                    ),
                  ),
                );
              }
            },
          ),
        ),

        // Selected trip preview
        if (selectedTrip != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 78,
            child: TripPreviewCard(
              trip: selectedTrip!,
              onClose: onClosePreview,
              onViewTrip: () => onViewTrip(selectedTrip!),
            ),
          ),

        // Trip selector
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: MapTripSelector(
            trips: trips,
            points: points,
            selectedTripId: selectedTripId,
            onAllSelected: onAllSelected,
            onTripSelected: onTripSelected,
          ),
        ),
      ],
    );
  }
}
