import 'package:flutter_test/flutter_test.dart';
import 'package:travl/core/utils/date_utils.dart';

void main() {
  group('daysBetween and generateTripDays', () {
    test('a single-day trip has one day', () {
      final day = DateTime(2026, 6, 1);
      expect(AppDateUtils.daysBetween(day, day), 1);
      expect(AppDateUtils.generateTripDays(day, day), hasLength(1));
    });

    test('allows 365 inclusive days and rejects 366', () {
      final start = DateTime(2026, 1, 1);
      expect(
        AppDateUtils.isTripLengthAllowed(
          start,
          start.add(const Duration(days: 364)),
        ),
        isTrue,
      );
      expect(
        AppDateUtils.isTripLengthAllowed(
          start,
          start.add(const Duration(days: 365)),
        ),
        isFalse,
      );
      expect(
        AppDateUtils.maxTripEndDate(start),
        DateTime(2026, 12, 31),
      );
    });

    test('counts inclusive calendar days across a long range', () {
      final start = DateTime(2026, 1, 1);
      final end = DateTime(2026, 3, 1);
      expect(AppDateUtils.daysBetween(start, end), 60);
      expect(AppDateUtils.generateTripDays(start, end), hasLength(60));
    });

    test('ignores the time of day when counting days', () {
      expect(
        AppDateUtils.daysBetween(
          DateTime(2026, 6, 1, 23, 30),
          DateTime(2026, 6, 3, 0, 15),
        ),
        3,
      );
    });

    test('keeps the same number of days across a DST spring-forward window',
        () {
      // US DST started on 8 March 2026. daysBetween uses calendar dates, so
      // the inclusive length stays stable even if local Duration arithmetic
      // would skip an hour.
      final start = DateTime(2026, 3, 7);
      final end = DateTime(2026, 3, 10);
      final days = AppDateUtils.generateTripDays(start, end);

      expect(AppDateUtils.daysBetween(start, end), 4);
      expect(days, hasLength(4));
      expect(days.first.day, 7);
    });

    test('generated days stay in chronological order', () {
      final days = AppDateUtils.generateTripDays(
        DateTime.utc(2026, 10, 24),
        DateTime.utc(2026, 10, 26),
      );

      expect(days.map((d) => d.day), [24, 25, 26]);
    });
  });

  group('formatting helpers', () {
    test('formats dates, times and day titles', () {
      final date = DateTime(2026, 1, 15, 14, 30);
      expect(AppDateUtils.formatDate(date), 'Jan 15, 2026');
      expect(AppDateUtils.formatTime(date), '14:30');
      expect(AppDateUtils.formatDateTime(date), 'Jan 15, 2026 14:30');
      expect(AppDateUtils.getDayTitle(2), 'Day 2');
    });

    test('formats medium dates with each app locale', () {
      final date = DateTime(2024, 4, 12);
      expect(AppDateUtils.formatMediumDate(date, 'en'), 'Apr 12, 2024');
      expect(AppDateUtils.formatMediumDate(date, 'es'), '12 abr 2024');
      expect(AppDateUtils.formatMediumDate(date, 'de'), '12. Apr. 2024');
      expect(AppDateUtils.formatMediumDate(date, 'fr'), '12 avr. 2024');
      expect(AppDateUtils.formatMediumDate(date, 'ja'), '2024年4月12日');
    });

    test('formats same-month, same-year and cross-year ranges', () {
      expect(
        AppDateUtils.formatDateRange(
          DateTime(2026, 1, 15),
          DateTime(2026, 1, 20),
        ),
        'Jan 15 - 20, 2026',
      );
      expect(
        AppDateUtils.formatDateRange(
          DateTime(2026, 1, 28),
          DateTime(2026, 2, 2),
        ),
        'Jan 28 - Feb 02, 2026',
      );
      expect(
        AppDateUtils.formatDateRange(
          DateTime(2025, 12, 30),
          DateTime(2026, 1, 2),
        ),
        'Dec 30, 2025 - Jan 02, 2026',
      );
    });

    test('isSameDay compares calendar dates only', () {
      expect(
        AppDateUtils.isSameDay(
          DateTime(2026, 6, 1, 1),
          DateTime(2026, 6, 1, 23),
        ),
        isTrue,
      );
      expect(
        AppDateUtils.isSameDay(DateTime(2026, 6, 1), DateTime(2026, 6, 2)),
        isFalse,
      );
    });
  });

  group('classifyTrip', () {
    final now = DateTime(2026, 6, 15, 12);

    test('marks a trip in progress as ongoing', () {
      expect(
        AppDateUtils.classifyTrip(
          startDate: DateTime(2026, 6, 10),
          endDate: DateTime(2026, 6, 20),
          now: now,
        ),
        TripScheduleStatus.ongoing,
      );
    });

    test('marks a future trip as upcoming', () {
      expect(
        AppDateUtils.classifyTrip(
          startDate: DateTime(2026, 6, 16),
          endDate: DateTime(2026, 6, 20),
          now: now,
        ),
        TripScheduleStatus.upcoming,
      );
    });

    test('marks a recently finished trip as recent', () {
      expect(
        AppDateUtils.classifyTrip(
          startDate: DateTime(2026, 6, 1),
          endDate: DateTime(2026, 6, 12),
          now: now,
        ),
        TripScheduleStatus.recent,
      );
    });

    test('archives a trip that ended more than 5 days ago', () {
      expect(
        AppDateUtils.classifyTrip(
          startDate: DateTime(2026, 5, 1),
          endDate: DateTime(2026, 6, 9),
          now: now,
        ),
        TripScheduleStatus.archived,
      );
    });

    test('keeps a trip ongoing on its first and last calendar day', () {
      expect(
        AppDateUtils.classifyTrip(
          startDate: DateTime(2026, 6, 15, 18),
          endDate: DateTime(2026, 6, 20),
          now: DateTime(2026, 6, 15, 9),
        ),
        TripScheduleStatus.ongoing,
      );
      expect(
        AppDateUtils.isTripOngoing(
          DateTime(2026, 6, 10),
          DateTime(2026, 6, 15),
          DateTime(2026, 6, 15, 23, 59),
        ),
        isTrue,
      );
      expect(
        AppDateUtils.classifyTrip(
          startDate: DateTime(2026, 6, 1),
          endDate: DateTime(2026, 6, 15, 8),
          now: DateTime(2026, 6, 15, 22),
        ),
        TripScheduleStatus.ongoing,
      );
    });

    test('archives using calendar days rather than the current clock time', () {
      expect(
        AppDateUtils.classifyTrip(
          startDate: DateTime(2026, 6, 1),
          endDate: DateTime(2026, 6, 10, 23),
          now: DateTime(2026, 6, 15, 1),
        ),
        TripScheduleStatus.recent,
      );
      expect(
        AppDateUtils.classifyTrip(
          startDate: DateTime(2026, 6, 1),
          endDate: DateTime(2026, 6, 9, 23),
          now: DateTime(2026, 6, 15, 1),
        ),
        TripScheduleStatus.archived,
      );
    });
  });
}
