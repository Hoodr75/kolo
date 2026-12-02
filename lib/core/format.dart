import 'package:intl/intl.dart';

/// Money is stored as integer kobo (1 naira = 100 kobo) to avoid
/// floating-point rounding. Display rounds to whole naira, the way people
/// in Nigeria talk about prices.
abstract final class Money {
  static final _whole =
      NumberFormat.currency(locale: 'en_US', symbol: '₦', decimalDigits: 0);
  static final _exact =
      NumberFormat.currency(locale: 'en_US', symbol: '₦', decimalDigits: 2);
  static final _compact = NumberFormat.compactCurrency(
      locale: 'en_US', symbol: '₦', decimalDigits: 0);
  static final _grouped = NumberFormat.decimalPattern('en_US');

  static const masked = '₦••••••';

  static String format(int kobo, {bool exact = false}) =>
      (exact ? _exact : _whole).format(kobo / 100);

  /// "+₦250,000" / "−₦18,500" with a true minus sign.
  static String signed(int kobo) {
    if (kobo == 0) return format(0);
    return '${kobo > 0 ? '+' : '−'}${format(kobo.abs())}';
  }

  static String compact(int kobo) => _compact.format(kobo / 100);

  /// For screen readers: "18,500 naira".
  static String spoken(int kobo) {
    final naira = (kobo.abs() / 100).round();
    final words = '${_grouped.format(naira)} naira';
    return kobo < 0 ? 'minus $words' : words;
  }

  /// Groups whole-naira digits as people type: "250000" -> "250,000".
  static String groupDigits(String digits) =>
      digits.isEmpty ? '' : _grouped.format(int.parse(digits));

  /// Parses a whole-naira entry ("250,000") into kobo. Returns null if empty
  /// or invalid.
  static int? parseNaira(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty || digits.length > 12) return null;
    return int.parse(digits) * 100;
  }
}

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
