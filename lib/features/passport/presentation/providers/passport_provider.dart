import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/geocoding_service.dart';
import '../../../trip/presentation/providers/trip_provider.dart';
import '../../data/passport_country_backfill.dart';

final passportCountryBackfillProvider = Provider<PassportCountryBackfill>((ref) {
  final repository = ref.watch(tripRepositoryProvider);
  return PassportCountryBackfill(
    lookup: (destination) async {
      final result = await GeocodingService.geocode(destination);
      return result?.countryCode;
    },
    writeCountryCode: (tripId, countryCode) {
      return repository.setTripCountryCode(
        tripId: tripId,
        countryCode: countryCode,
      );
    },
  );
});
