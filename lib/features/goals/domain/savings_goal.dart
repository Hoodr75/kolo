import 'package:flutter/widgets.dart';

@immutable
class Contribution {
  const Contribution({
    required this.id,
    required this.amount,
    required this.date,
    required this.label,
  });

  final String id;

  /// Positive for money in, negative for a withdrawal.
  final int amount;
  final DateTime date;
  final String label;
}

@immutable
class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.art,
    required this.target,
    required this.targetDate,
    required this.monthlyPlan,
    required this.contributions,
    this.lockedUntil,
  });

  final String id;
  final String name;

  /// Key of the 3D icon in `assets/art/`, for example `groceries`.
  final String art;
  final int target;
  final DateTime targetDate;

  /// Planned automatic contribution each budget period.
  final int monthlyPlan;
  final List<Contribution> contributions;

  /// A self-imposed lock: withdrawals need the person to confirm their
  /// identity and break the lock first.
  final DateTime? lockedUntil;

  int get saved => contributions.fold(0, (sum, c) => sum + c.amount);
  int get remaining => (target - saved).clamp(0, target);
  double get progress => target == 0 ? 0 : (saved / target).clamp(0.0, 1.0);
  bool get isComplete => saved >= target;

  bool isLocked(DateTime now) =>
      lockedUntil != null && now.isBefore(lockedUntil!);

  /// Whole months from [now] until the target date, at least 1.
  int monthsLeft(DateTime now) {
    final months =
        (targetDate.year - now.year) * 12 +
        targetDate.month -
        now.month -
        (targetDate.day < now.day ? 1 : 0);
    return months < 1 ? 1 : months;
  }

  /// What the person needs to put in each month to finish on time.
  int neededPerMonth(DateTime now) =>
      isComplete ? 0 : (remaining / monthsLeft(now)).ceil();

  bool isOnTrack(DateTime now) =>
      isComplete || monthlyPlan >= neededPerMonth(now);

  /// When the goal completes at the current monthly plan.
  DateTime? projectedFinish(DateTime now) {
    if (isComplete) return null;
    if (monthlyPlan <= 0) return null;
    final months = (remaining / monthlyPlan).ceil();
    return DateTime(now.year, now.month + months, 1);
  }

  SavingsGoal copyWith({
    List<Contribution>? contributions,
    DateTime? lockedUntil,
    bool clearLock = false,
    int? monthlyPlan,
  }) => SavingsGoal(
    id: id,
    name: name,
    art: art,
    target: target,
    targetDate: targetDate,
    monthlyPlan: monthlyPlan ?? this.monthlyPlan,
    contributions: contributions ?? this.contributions,
    lockedUntil: clearLock ? null : (lockedUntil ?? this.lockedUntil),
  );
}
