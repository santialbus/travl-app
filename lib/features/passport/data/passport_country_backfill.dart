import '../../../core/utils/country_code.dart';
import '../../trip/domain/entities/trip_entity.dart';
import '../domain/passport_stamp_builder.dart';

typedef CountryCodeLookup = Future<String?> Function(String destination);
typedef CountryCodeWriter = Future<void> Function(
  String tripId,
  String countryCode,
);
typedef BackfillDelay = Future<void> Function(Duration duration);

/// Lazily fills missing trip `countryCode` values from Nominatim.
///
/// Lookups run sequentially with a 1 request/second gap. Each trip is geocoded
/// at most once per process, and the persisted write contains only
/// `countryCode`. A completed lookup that finds no code stores an empty string
/// so the same destination is not requested again after a restart.
class PassportCountryBackfill {
  PassportCountryBackfill({
    required this.lookup,
    required this.writeCountryCode,
    BackfillDelay? delay,
    this.minInterval = const Duration(seconds: 1),
  }) : delay = delay ?? Future<void>.delayed;

  final CountryCodeLookup lookup;
  final CountryCodeWriter writeCountryCode;
  final BackfillDelay delay;
  final Duration minInterval;

  final Set<String> _attemptedTripIds = <String>{};
  Future<void>? _inFlight;

  Set<String> get attemptedTripIds => Set<String>.unmodifiable(_attemptedTripIds);

  Future<void> run(List<TripEntity> trips) {
    final previous = _inFlight;
    final next = () async {
      if (previous != null) {
        try {
          await previous;
        } catch (_) {}
      }
      await _run(trips);
    }();
    _inFlight = next;
    return next;
  }

  Future<void> _run(List<TripEntity> trips) async {
    final pending = trips
        .where(tripNeedsCountryCodeBackfill)
        .where((trip) => !_attemptedTripIds.contains(trip.id))
        .toList();

    var didLookup = false;
    for (final trip in pending) {
      if (didLookup) {
        await delay(minInterval);
      }
      didLookup = true;
      _attemptedTripIds.add(trip.id);

      String? resolved;
      try {
        resolved = normalizeCountryCode(await lookup(trip.destination));
      } catch (_) {
        // Network failures stay unmarked in Firestore so a later session can
        // retry, but this process will not geocode the same trip again.
        continue;
      }

      await writeCountryCode(trip.id, resolved ?? '');
    }
  }
}
