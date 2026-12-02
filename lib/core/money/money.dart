import 'package:intl/intl.dart';

/// Money is stored as integer kobo (1 naira = 100 kobo) to avoid
/// floating-point rounding. Display rounds to whole naira, the way people
/// in Nigeria talk about prices.
abstract final class Money {
  static final _whole = NumberFormat.currency(
    locale: 'en_US',
    symbol: '₦',
    decimalDigits: 0,
  );
  static final _exact = NumberFormat.currency(
    locale: 'en_US',
    symbol: '₦',
    decimalDigits: 2,
  );
  static final _compact = NumberFormat.compactCurrency(
    locale: 'en_US',
    symbol: '₦',
    decimalDigits: 0,
  );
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

  /// How people say amounts out loud: "₦950", "₦18.5k", "₦1.25m".
  static String short(int kobo) {
    final naira = kobo.abs() / 100;
    final sign = kobo < 0 ? '−' : '';
    String trim(double v, int digits) {
      final s = v.toStringAsFixed(digits);
      return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
    }

    if (naira < 1000) return '$sign₦${naira.round()}';
    if (naira < 1000000) {
      return '$sign₦${trim(naira / 1000, naira < 100000 ? 1 : 0)}k';
    }
    return '$sign₦${trim(naira / 1000000, 2)}m';
  }

  /// The number without the ₦, for layouts that set the sign separately.
  static String digits(int kobo) => _grouped.format((kobo.abs() / 100).round());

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
