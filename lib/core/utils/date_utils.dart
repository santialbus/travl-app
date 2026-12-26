import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  static String get _locale => Intl.getCurrentLocale();

  static DateFormat _format(String pattern) => DateFormat(pattern, _locale);

  /// Format date as "Jan 15, 2024"
  static String formatDate(DateTime date) {
    return _format('MMM dd, yyyy').format(date);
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