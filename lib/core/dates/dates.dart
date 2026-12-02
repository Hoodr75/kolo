import 'package:intl/intl.dart';

abstract final class Dates {
  static final _dayHeader = DateFormat('EEEE, d MMMM');
  static final _dayHeaderWithYear = DateFormat('EEEE, d MMMM y');
  static final _short = DateFormat('d MMM');
  static final _monthYear = DateFormat('MMMM y');
  static final _full = DateFormat('d MMMM y');
  static final _time = DateFormat('h:mm a');

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String dayHeader(DateTime day, DateTime now) {
    if (sameDay(day, now)) return 'Today';
    if (sameDay(day, now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return day.year == now.year
        ? _dayHeader.format(day)
        : _dayHeaderWithYear.format(day);
  }

  static String short(DateTime d) => _short.format(d);
  static String monthYear(DateTime d) => _monthYear.format(d);
  static String full(DateTime d) => _full.format(d);
  static String time(DateTime d) => _time.format(d);

  static String range(DateTime start, DateTime endInclusive) =>
      '${short(start)} – ${short(endInclusive)}';

  static String ordinal(int day) {
    if (day >= 11 && day <= 13) return '${day}th';
    return switch (day % 10) {
      1 => '${day}st',
      2 => '${day}nd',
      3 => '${day}rd',
      _ => '${day}th',
    };
  }
}
