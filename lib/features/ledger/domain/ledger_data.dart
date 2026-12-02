import 'package:flutter/widgets.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';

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
