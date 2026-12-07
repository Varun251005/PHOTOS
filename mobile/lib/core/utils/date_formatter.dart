/// Lightweight date formatting helpers for local-first UI display.
abstract final class DateFormatter {
  static const List<String> _months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// Formats a date as e.g. `June 14, 2005`.
  static String formatReadableDate(DateTime date) {
    final monthName = _months[date.month - 1];
    return '$monthName ${date.day}, ${date.year}';
  }

  /// Formats a date as month and year, e.g. `June 2025`.
  static String formatMonthYear(DateTime date) {
    final monthName = _months[date.month - 1];
    return '$monthName ${date.year}';
  }

  /// Formats a date-only string `YYYY-MM-DD` for timezone-safe persistence.
  static String toIsoDateOnly(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Parses an ISO date-only string `YYYY-MM-DD`.
  static DateTime parseIsoDateOnly(String value) {
    final parts = value.split('-');
    if (parts.length != 3) {
      throw FormatException('Invalid date format: $value');
    }
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw FormatException('Invalid calendar date: $value');
    }
    return parsed;
  }
}
