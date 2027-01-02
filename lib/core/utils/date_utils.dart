import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

class AppDateUtils {
  AppDateUtils._();

  static String get _locale => Intl.getCurrentLocale();

  static DateFormat _format(String pattern) => DateFormat(pattern, _locale);

  /// Format date as "Jan 15, 2024"
  static String formatDate(DateTime date) {
    return _format('MMM dd, yyyy').format(date);
  }

  /// Locale medium date, e.g. "Apr 12, 2024", "12 abr 2024", "2024年4月12日".
  static String formatMediumDate(DateTime date, [String? locale]) {
    return DateFormat.yMMMd(locale ?? _locale).format(date);
  }

  /// Format time as "14:30"
  static String formatTime(DateTime time) {
    return _format('HH:mm').format(time);
  }

  /// Format datetime as "Jan 15, 2024 14:30"
  static String formatDateTime(DateTime dateTime) {
    return _format('MMM dd, yyyy HH:mm').format(dateTime);
  }

  /// Date without time, used for trip status comparisons.
  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static bool isTripOngoing(
    DateTime start,
    DateTime end, [
    DateTime? now,
  ]) {
    final today = dateOnly(now ?? DateTime.now());
    return !today.isBefore(dateOnly(start)) && !today.isAfter(dateOnly(end));
  }

  static bool isTripUpcoming(DateTime start, [DateTime? now]) {
    return dateOnly(start).isAfter(dateOnly(now ?? DateTime.now()));
  }

  static bool isTripEnded(DateTime end, [DateTime? now]) {
    return dateOnly(end).isBefore(dateOnly(now ?? DateTime.now()));
  }

  /// Get number of days between two dates
  static int daysBetween(DateTime start, DateTime end) {
    final startDate = dateOnly(start);
    final endDate = dateOnly(end);
    return endDate.difference(startDate).inDays + 1;
  }

  /// Last inclusive end date for a trip that starts on [start].
  static DateTime maxTripEndDate(DateTime start) {
    return dateOnly(start).add(
      const Duration(days: AppConstants.maxTripDays - 1),
    );
  }

  static bool isTripLengthAllowed(DateTime start, DateTime end) {
    if (dateOnly(end).isBefore(dateOnly(start))) return false;
    return daysBetween(start, end) <= AppConstants.maxTripDays;
  }

  /// Generate list of days for a trip
  static List<DateTime> generateTripDays(DateTime start, DateTime end) {
    final days = <DateTime>[];
    final numberOfDays = daysBetween(start, end);

    for (int i = 0; i < numberOfDays; i++) {
      days.add(start.add(Duration(days: i)));
    }

    return days;
  }

  /// Check if two dates are the same day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Get day title (e.g., "Day 1", "Day 2")
  static String getDayTitle(int dayNumber) {
    return 'Day $dayNumber';
  }

  /// Days after a trip ends before it is archived.
  static const int archiveAfterDays = 5;

  /// Classifies a trip as ongoing, upcoming, recent or archived.
  ///
  /// Comparisons use calendar days so a trip stays ongoing through its last day:
  /// - ongoing: today is on or between the start and end dates
  /// - upcoming: the start date is after today
  /// - recent: the trip has ended, but the end date is within [archiveAfterDays]
  /// - archived: the end date is before the archive threshold
  static TripScheduleStatus classifyTrip({
    required DateTime startDate,
    required DateTime endDate,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final today = dateOnly(current);
    final archiveThreshold =
        today.subtract(const Duration(days: archiveAfterDays));

    if (isTripOngoing(startDate, endDate, current)) {
      return TripScheduleStatus.ongoing;
    }
    if (isTripUpcoming(startDate, current)) {
      return TripScheduleStatus.upcoming;
    }
    if (isTripEnded(endDate, current) &&
        !dateOnly(endDate).isBefore(archiveThreshold)) {
      return TripScheduleStatus.recent;
    }
    if (dateOnly(endDate).isBefore(archiveThreshold)) {
      return TripScheduleStatus.archived;
    }
    return TripScheduleStatus.unclassified;
  }

  /// Format date range as "Jan 15 - 20, 2024"
  static String formatDateRange(DateTime start, DateTime end) {
    if (start.year == end.year && start.month == end.month) {
      return '${_format('MMM dd').format(start)} - ${_format('dd, yyyy').format(end)}';
    } else if (start.year == end.year) {
      return '${_format('MMM dd').format(start)} - ${_format('MMM dd, yyyy').format(end)}';
    } else {
      return '${_format('MMM dd, yyyy').format(start)} - ${_format('MMM dd, yyyy').format(end)}';
    }
  }
}

enum TripScheduleStatus { ongoing, upcoming, recent, archived, unclassified }
