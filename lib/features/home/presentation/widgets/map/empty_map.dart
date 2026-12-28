import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/localization/app_strings.dart';
import '../../../../../core/theme/app_colors.dart';
import 'map_chrome.dart';

class EmptyMap extends ConsumerStatefulWidget {
  const EmptyMap();

  @override
  ConsumerState<EmptyMap> createState() => _EmptyMapState();
}

class _EmptyMapState extends ConsumerState<EmptyMap> {
  final MapController _mapController = MapController();
  bool _showCard = true;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          MapBackground(
            mapController: _mapController,
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: FloatingMapHeader(
              title: context.tr('map_title'),
              subtitle: context.tr('map_subtitle'),
            ),
          ),
          if (_showCard)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: MapGlassContainer(
                  borderRadius: 24,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 30,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.map_rounded,
                          size: 34,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        ref.tr('no_destinations'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ref.tr('no_destinations_description'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.65),
                            ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () => setState(() => _showCard = false),
                        child: Text(ref.tr('view_map')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
