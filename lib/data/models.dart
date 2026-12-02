import 'package:flutter/widgets.dart';

/// All money values are integer kobo.

enum TxnKind { expense, income }

@immutable
class BudgetCategory {
  const BudgetCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.budget,
    this.isBill = false,
  });

  final String id;
  final String name;
  final IconData icon;
  final Color color;

  /// Budget for one budget period, in kobo.
  final int budget;

  /// Bills are fixed commitments (power, TV, internet). They are left out of
  /// the spending-pace chart so a bill on day 2 doesn't look like overspending.
  final bool isBill;

  BudgetCategory copyWith({int? budget}) => BudgetCategory(
        id: id,
        name: name,
        icon: icon,
        color: color,
        budget: budget ?? this.budget,
        isBill: isBill,
      );
}

@immutable
class Txn {
  const Txn({
    required this.id,
    required this.title,
    required this.amount,
    required this.kind,
    required this.date,
    this.categoryId,
    this.note,
    this.recurring = false,
  }) : assert(amount > 0, 'Amounts are positive; kind gives the direction.');

  final String id;
  final String title;
  final int amount;
  final TxnKind kind;
  final DateTime date;

  /// Null for income.
  final String? categoryId;
  final String? note;
  final bool recurring;

  bool get isExpense => kind == TxnKind.expense;

  /// Signed value: negative for spending.
  int get signedAmount => isExpense ? -amount : amount;

  Txn copyWith({String? categoryId, String? note}) => Txn(
        id: id,
        title: title,
        amount: amount,
        kind: kind,
        date: date,
        categoryId: categoryId ?? this.categoryId,
        note: note ?? this.note,
        recurring: recurring,
      );
}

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
    required this.icon,
    required this.target,
    required this.targetDate,
    required this.monthlyPlan,
    required this.contributions,
    this.lockedUntil,
  });

  final String id;
  final String name;
  final IconData icon;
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
    final months = (targetDate.year - now.year) * 12 +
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
  }) =>
      SavingsGoal(
        id: id,
        name: name,
        icon: icon,
        target: target,
        targetDate: targetDate,
        monthlyPlan: monthlyPlan ?? this.monthlyPlan,
        contributions: contributions ?? this.contributions,
        lockedUntil: clearLock ? null : (lockedUntil ?? this.lockedUntil),
      );
}

@immutable
class Profile {
  const Profile({
    required this.firstName,
    required this.lastName,
    required this.expectedIncome,
  });

  final String firstName;
  final String lastName;

  /// Expected take-home pay per budget period.
  final int expectedIncome;

  String get initials => '${firstName[0]}${lastName[0]}'.toUpperCase();
  String get fullName => '$firstName $lastName';

  Profile copyWith({int? expectedIncome}) => Profile(
        firstName: firstName,
        lastName: lastName,
        expectedIncome: expectedIncome ?? this.expectedIncome,
      );
}

@immutable
class LedgerData {
  const LedgerData({
    required this.profile,
    required this.categories,
    required this.transactions,
    required this.goals,
  });

  final Profile profile;
  final List<BudgetCategory> categories;

  /// Newest first.
  final List<Txn> transactions;
  final List<SavingsGoal> goals;

  BudgetCategory? category(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  SavingsGoal? goal(String id) {
    for (final g in goals) {
      if (g.id == id) return g;
    }
    return null;
  }

  LedgerData copyWith({
    Profile? profile,
    List<BudgetCategory>? categories,
    List<Txn>? transactions,
    List<SavingsGoal>? goals,
  }) =>
      LedgerData(
        profile: profile ?? this.profile,
        categories: categories ?? this.categories,
        transactions: transactions ?? this.transactions,
        goals: goals ?? this.goals,
      );
}
