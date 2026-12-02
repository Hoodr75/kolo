import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/format.dart';
import '../data/budget_period.dart';
import '../data/models.dart';

/// How a category is tracking. Shown with an icon and a word, never colour
/// alone.
enum PaceStatus {
  onTrack('On track'),
  atRisk('At risk'),
  over('Over budget'),
  paid('Paid'),
  upcoming('Due');

  const PaceStatus(this.label);
  final String label;

  bool get needsAttention => this == atRisk || this == over;
}

@immutable
class CategoryProgress {
  const CategoryProgress({
    required this.category,
    required this.spent,
    required this.elapsed,
  });

  final BudgetCategory category;
  final int spent;

  /// Share of the period elapsed (0-1), for the pace marker.
  final double elapsed;

  int get budget => category.budget;
  int get left => budget - spent;
  double get ratio => budget == 0 ? (spent > 0 ? 1 : 0) : spent / budget;

  /// Where spending "should" be by today.
  int get expected => (budget * elapsed).round();

  PaceStatus get status {
    if (spent > budget) return PaceStatus.over;
    if (category.isBill) {
      return spent >= budget * 0.9 ? PaceStatus.paid : PaceStatus.upcoming;
    }
    // Allow 10% (and at least ₦1,000) of slack before calling it at risk.
    // (Not `clamp(…, 1 << 40)`: shifts are 32-bit on the web, which made the
    // upper bound 0.)
    final slack = math.max(100000, (budget * 0.1).round());
    if (elapsed < 1 && spent > expected + slack) return PaceStatus.atRisk;
    return PaceStatus.onTrack;
  }
}

/// Everything the Overview and Budgets screens need for one period.
@immutable
class PeriodSummary {
  const PeriodSummary._({
    required this.period,
    required this.asOf,
    required this.expectedIncome,
    required this.incomeReceived,
    required this.everydayBudget,
    required this.everydaySpent,
    required this.billsBudget,
    required this.billsSpent,
    required this.savingsPlanned,
    required this.categories,
    required this.cumulativeEveryday,
    required this.previousAtSameDay,
  });

  factory PeriodSummary.of(LedgerData data, BudgetPeriod period, DateTime now) {
    final asOf = period.contains(now)
        ? now
        : (now.isBefore(period.start) ? period.start : period.lastDay);
    final inPeriod = data.transactions.where((t) => period.contains(t.date));
    final elapsed = period.contains(now)
        ? period.elapsedFraction(now)
        : (now.isBefore(period.start) ? 0.0 : 1.0);

    final spentBy = <String, int>{};
    var income = 0;
    var everydaySpent = 0;
    var billsSpent = 0;
    final daily = List<int>.filled(period.lengthInDays, 0);
    for (final t in inPeriod) {
      if (!t.isExpense) {
        income += t.amount;
        continue;
      }
      final category = data.category(t.categoryId);
      spentBy[t.categoryId ?? ''] = (spentBy[t.categoryId ?? ''] ?? 0) + t.amount;
      if (category?.isBill ?? false) {
        billsSpent += t.amount;
      } else {
        everydaySpent += t.amount;
        daily[period.dayIndex(t.date)] += t.amount;
      }
    }

    final todayIndex = period.dayIndex(asOf);
    final cumulative = <int>[];
    var running = 0;
    for (var i = 0; i <= todayIndex; i++) {
      running += daily[i];
      cumulative.add(running);
    }

    // Everyday spending in the previous period up to the same day.
    final previous = period.previous;
    final cutoff = previous.start.add(Duration(days: todayIndex + 1));
    final previousAtSameDay = data.transactions
        .where((t) =>
            t.isExpense &&
            !(data.category(t.categoryId)?.isBill ?? false) &&
            previous.contains(t.date) &&
            t.date.isBefore(cutoff))
        .fold(0, (sum, t) => sum + t.amount);
    final hasPrevious =
        data.transactions.any((t) => previous.contains(t.date));

    final categories = [
      for (final c in data.categories)
        CategoryProgress(category: c, spent: spentBy[c.id] ?? 0, elapsed: elapsed),
    ];

    return PeriodSummary._(
      period: period,
      asOf: asOf,
      expectedIncome: data.profile.expectedIncome,
      incomeReceived: income,
      everydayBudget: data.categories
          .where((c) => !c.isBill)
          .fold(0, (sum, c) => sum + c.budget),
      everydaySpent: everydaySpent,
      billsBudget:
          data.categories.where((c) => c.isBill).fold(0, (s, c) => s + c.budget),
      billsSpent: billsSpent,
      savingsPlanned: data.goals
          .where((g) => !g.isComplete)
          .fold(0, (sum, g) => sum + g.monthlyPlan),
      categories: categories,
      cumulativeEveryday: cumulative,
      previousAtSameDay: hasPrevious ? previousAtSameDay : null,
    );
  }

  final BudgetPeriod period;
  final DateTime asOf;
  final int expectedIncome;
  final int incomeReceived;
  final int everydayBudget;
  final int everydaySpent;
  final int billsBudget;
  final int billsSpent;
  final int savingsPlanned;
  final List<CategoryProgress> categories;

  /// Cumulative everyday spending at the end of each day up to today.
  final List<int> cumulativeEveryday;

  /// Everyday spending in the previous period at the same point, or null
  /// with no history.
  final int? previousAtSameDay;

  int get totalBudget => everydayBudget + billsBudget;
  int get totalSpent => everydaySpent + billsSpent;

  /// Bills count at whichever is higher: what was budgeted or what was paid.
  int get billsCommitted => billsSpent > billsBudget ? billsSpent : billsBudget;

  /// Safe to spend = expected income − savings plan − bills − everyday
  /// spending so far. Negative means the plan is overspent.
  int get safeToSpend =>
      expectedIncome - savingsPlanned - billsCommitted - everydaySpent;

  int get daysLeft => period.daysLeft(asOf);

  int get perDay => safeToSpend <= 0 ? 0 : safeToSpend ~/ daysLeft;

  /// Everyday spending compared with the previous period at the same day.
  /// Negative means less than last time.
  int? get changeVersusPrevious => previousAtSameDay == null
      ? null
      : everydaySpent - previousAtSameDay!;

  /// Ideal everyday spending by today if spread evenly over the period.
  int get idealToDate =>
      (everydayBudget * (period.dayIndex(asOf) + 1) / period.lengthInDays)
          .round();

  List<CategoryProgress> get everyday =>
      categories.where((c) => !c.category.isBill).toList();
  List<CategoryProgress> get bills =>
      categories.where((c) => c.category.isBill).toList();

  /// Categories to surface on Overview, worst first.
  List<CategoryProgress> get needingAttention => categories
      .where((c) => c.status.needsAttention)
      .toList()
    ..sort((a, b) => b.ratio.compareTo(a.ratio));

  /// One plain sentence for the pace chart, written for screen readers too.
  String paceSentence() {
    final change = changeVersusPrevious;
    if (change == null) {
      final diff = everydaySpent - idealToDate;
      if (diff.abs() < 100000) return 'Spending is right on pace.';
      return diff < 0
          ? '${Money.format(-diff)} under pace for this point in the period.'
          : '${Money.format(diff)} over pace for this point in the period.';
    }
    if (change.abs() < 100000) return 'About the same as this time last period.';
    return change < 0
        ? '${Money.format(-change)} less than this time last period.'
        : '${Money.format(change)} more than this time last period.';
  }
}

/// Transactions grouped by calendar day, newest first.
List<(DateTime, List<Txn>)> groupByDay(Iterable<Txn> transactions) {
  final groups = <DateTime, List<Txn>>{};
  for (final t in transactions) {
    (groups[Dates.dateOnly(t.date)] ??= []).add(t);
  }
  final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final d in days) (d, groups[d]!)];
}
