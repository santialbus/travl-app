import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:travl/core/providers/geocoding_provider.dart';
import 'package:travl/features/trip/domain/entities/trip_entity.dart';
import 'package:travl/features/trip/presentation/providers/trip_provider.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import 'map/empty_map.dart';
import 'map/geocoded_map.dart';
import 'map/map_chrome.dart';

class MapTab extends ConsumerStatefulWidget {
  final String userId;

  const MapTab({super.key, required this.userId});

  @override
  ConsumerState<MapTab> createState() => _MapTabState();
}

class _MapTabState extends ConsumerState<MapTab> {
  final MapController _mapController = MapController();
  String? _selectedTripId;
  bool _hasInitialFit = false;

  @override
  Widget build(BuildContext context) {
    final tripsAsync = ref.watch(userTripsProvider(widget.userId));

    return tripsAsync.when(
      loading: () => _buildLoading(context),
      error: (error, _) => _buildError(context, error),
      data: (trips) {
        if (trips.isEmpty) {
          return const EmptyMap();
        }

        final selectedTrip = _selectedTripId == null
            ? null
            : trips.cast<TripEntity?>().firstWhere(
                  (trip) => trip?.id == _selectedTripId,
                  orElse: () => null,
                );

        return SafeArea(
          child: GeocodedMap(
            trips: trips,
            mapController: _mapController,
            selectedTripId: _selectedTripId,
            selectedTrip: selectedTrip,
            hasInitialFit: _hasInitialFit,
            onInitialFitDone: () {
              if (mounted) {
                setState(() => _hasInitialFit = true);
              }
            },
            onTripSelected: (trip, point) {
              setState(() => _selectedTripId = trip.id);
              _mapController.move(point, 8.0);
            },
            onMarkerTap: (trip) {
              setState(() => _selectedTripId = trip.id);
            },
            onAllSelected: () {
              setState(() => _selectedTripId = null);
              _fitAllTrips(trips);
            },
            onClosePreview: () {
              setState(() => _selectedTripId = null);
            },
            onViewTrip: (trip) {
              context.push('/trip/${trip.id}');
            },
          ),
        );
      },
    );
  }

  Widget _buildLoading(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          MapBackground(mapController: _mapController),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: FloatingMapHeader(
              title: context.tr('map_title'),
              subtitle: context.tr('map_subtitle'),
            ),
          ),
          Center(
            child: MapGlassContainer(
              borderRadius: 20,
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 14,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    context.tr('loading_destinations'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    return SafeArea(
      child: Stack(
        children: [
          MapBackground(mapController: _mapController),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: FloatingMapHeader(
              title: context.tr('map_title'),
              subtitle: context.tr('map_subtitle'),
            ),
          ),
          Center(
            child: MapGlassContainer(
              borderRadius: 20,
              padding: const EdgeInsets.all(20),
              child: Text(
                '${context.tr('error_prefix')} $error',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _fitAllTrips(List<TripEntity> trips) {
    final points = <LatLng>[];

    for (final trip in trips) {
      final point = ref.read(geocodingProvider(trip.destination)).valueOrNull;

      if (point != null) {
        points.add(
          LatLng(point.latitude, point.longitude),
        );
      }
    }

    if (points.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (points.length == 1) {
        _mapController.move(points.first, 8.0);
        return;
      }

      final bounds = LatLngBounds.fromPoints(points);

      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.fromLTRB(70, 140, 70, 150),
        ),
      );
    });
  }
}
