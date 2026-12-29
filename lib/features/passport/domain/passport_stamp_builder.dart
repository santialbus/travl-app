import '../../../core/utils/country_code.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/destination_parts.dart';
import '../../trip/domain/entities/trip_entity.dart';
import 'passport_stamp.dart';

const int passportStampsPerPage = 4;

/// Derives one stamp per visited country from the user's existing trips.
///
/// A trip counts once its start date is today or earlier. Future trips and
/// trips without a usable [TripEntity.countryCode] are ignored. Repeat visits
/// collapse into a single stamp that keeps the first visit's date. The stored
/// destination country name is kept only as a fallback for unknown codes.
List<PassportStamp> derivePassportStamps(
  List<TripEntity> trips, {
  DateTime? now,
}) {
  final today = AppDateUtils.dateOnly(now ?? DateTime.now());
  final grouped = <String, List<TripEntity>>{};

  for (final trip in trips) {
    final start = AppDateUtils.dateOnly(trip.startDate);
    if (start.isAfter(today)) continue;

    final code = normalizeCountryCode(trip.countryCode);
    if (code == null) continue;

    grouped.putIfAbsent(code, () => <TripEntity>[]).add(trip);
  }

  final stamps = grouped.entries.map((entry) {
    final visits = [...entry.value]
      ..sort((a, b) {
        final byDate = a.startDate.compareTo(b.startDate);
        if (byDate != 0) return byDate;
        return a.id.compareTo(b.id);
      });
    final first = visits.first;
    final parts = DestinationParts.parse(first.destination);
    return PassportStamp(
      countryCode: entry.key,
      countryName: parts.countryName,
      firstVisitDate: first.startDate,
      visitCount: visits.length,
    );
  }).toList()
    ..sort((a, b) {
      final byDate = a.firstVisitDate.compareTo(b.firstVisitDate);
      if (byDate != 0) return byDate;
      return a.countryCode.compareTo(b.countryCode);
    });

  return stamps;
}

List<List<PassportStamp>> paginatePassportStamps(
  List<PassportStamp> stamps, {
  int perPage = passportStampsPerPage,
}) {
  if (stamps.isEmpty) return const [];
  final pages = <List<PassportStamp>>[];
  for (var i = 0; i < stamps.length; i += perPage) {
    final end = (i + perPage < stamps.length) ? i + perPage : stamps.length;
    pages.add(stamps.sublist(i, end));
  }
  return pages;
}

bool tripNeedsCountryCodeBackfill(TripEntity trip) => trip.countryCode == null;
