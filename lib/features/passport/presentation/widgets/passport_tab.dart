import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../trip/domain/entities/trip_entity.dart';
import '../../../trip/presentation/providers/trip_provider.dart';
import '../../domain/passport_stamp_builder.dart';
import '../providers/passport_provider.dart';
import 'passport_book.dart';

class PassportTab extends ConsumerStatefulWidget {
  final String userId;

  const PassportTab({super.key, required this.userId});

  @override
  ConsumerState<PassportTab> createState() => _PassportTabState();
}

class _PassportTabState extends ConsumerState<PassportTab> {
  @override
  Widget build(BuildContext context) {
    final tripsAsync = ref.watch(userTripsProvider(widget.userId));

    ref.listen<AsyncValue<List<TripEntity>>>(
      userTripsProvider(widget.userId),
      (previous, next) {
        next.whenData(_backfillMissingCountryCodes);
      },
    );

    return tripsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Text('${context.tr('error_prefix')} $error'),
      ),
      data: (trips) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _backfillMissingCountryCodes(trips);
        });

        final stamps = derivePassportStamps(trips);
        final resolving = trips.any(tripNeedsCountryCodeBackfill);

        return ResponsiveBody(
          child: PassportBook(
            stamps: stamps,
            isResolving: resolving,
          ),
        );
      },
    );
  }

  void _backfillMissingCountryCodes(List<TripEntity> trips) {
    if (!trips.any(tripNeedsCountryCodeBackfill)) return;
    ref.read(passportCountryBackfillProvider).run(trips);
  }
}
