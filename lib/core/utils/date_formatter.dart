import 'package:intl/intl.dart';

/// Formatter utility for dates formatted in Indonesian locale.
class DateFormatter {
  DateFormatter._();

  /// Formats date to e.g. "12 November 2026"
  static String formatFull(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('d MMMM yyyy', 'id_ID').format(date);
  }

  /// Formats date to e.g. "12 Nov 2026"
  static String formatMedium(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('d MMM yyyy', 'id_ID').format(date);
  }

  /// Formats date to e.g. "12 Nov"
  static String formatShort(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('d MMM', 'id_ID').format(date);
  }

  /// Formats date range e.g. "1 - 7 Nov 2026" or "28 Okt - 4 Nov 2026"
  static String formatRange(DateTime? start, DateTime? end) {
    if (start == null && end == null) return '-';
    if (start != null && end == null) return formatMedium(start);
    if (start == null && end != null) return formatMedium(end);

    if (start!.year == end!.year && start.month == end.month) {
      return '${start.day} - ${end.day} ${DateFormat('MMM yyyy', 'id_ID').format(end)}';
    } else if (start.year == end.year) {
      return '${start.day} ${DateFormat('MMM', 'id_ID').format(start)} - ${end.day} ${DateFormat('MMM yyyy', 'id_ID').format(end)}';
    }
    return '${formatMedium(start)} - ${formatMedium(end)}';
  }

  /// Parses an ISO 8601 date string (e.g. 2026-11-01) safely
  static DateTime? parse(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return null;
    return DateTime.tryParse(dateStr);
  }

  /// Formats to DB date string "YYYY-MM-DD"
  static String toIsoDateOnly(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }
}
