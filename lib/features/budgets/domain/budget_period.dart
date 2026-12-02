import 'package:flutter/foundation.dart';
import 'package:kolo/core/dates/dates.dart';

/// A budget period that starts on a chosen day of the month, for example
/// payday on the 25th, and runs until the day before the next one.
@immutable
class BudgetPeriod {
  const BudgetPeriod._(this.start, this.end, this.startDay);

  /// The period that contains [date].
  factory BudgetPeriod.containing(DateTime date, {required int startDay}) {
    assert(startDay >= 1 && startDay <= 28);
    final day = Dates.dateOnly(date);
    var start = DateTime(day.year, day.month, startDay);
    if (start.isAfter(day)) start = DateTime(day.year, day.month - 1, startDay);
    return BudgetPeriod._(
      start,
      DateTime(start.year, start.month + 1, startDay),
      startDay,
    );
  }

  /// First day, midnight.
  final DateTime start;

  /// First day of the next period, midnight (exclusive).
  final DateTime end;
  final int startDay;

  DateTime get lastDay => end.subtract(const Duration(days: 1));

  int get lengthInDays => _daysBetween(start, end);

  BudgetPeriod get previous => BudgetPeriod.containing(
    start.subtract(const Duration(days: 1)),
    startDay: startDay,
  );

  BudgetPeriod get next => BudgetPeriod.containing(end, startDay: startDay);

  bool contains(DateTime d) => !d.isBefore(start) && d.isBefore(end);

  /// Zero-based index of the day [d] falls on.
  int dayIndex(DateTime d) =>
      _daysBetween(start, Dates.dateOnly(d)).clamp(0, lengthInDays - 1);

  /// Days remaining including today.
  int daysLeft(DateTime now) => lengthInDays - dayIndex(now);

  /// Share of the period elapsed at the end of today (0-1).
  double elapsedFraction(DateTime now) {
    if (now.isBefore(start)) return 0;
    if (!now.isBefore(end)) return 1;
    return (dayIndex(now) + 1) / lengthInDays;
  }

  String get label => Dates.range(start, lastDay);

  static int _daysBetween(DateTime a, DateTime b) =>
      // Use UTC dates so daylight-saving shifts never produce an off-by-one.
      DateTime.utc(
        b.year,
        b.month,
        b.day,
      ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  @override
  bool operator ==(Object other) =>
      other is BudgetPeriod && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
