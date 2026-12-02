import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// Converts between Kolo's domain models and Firestore documents.
///
/// The document shapes match docs/ARCHITECTURE.md and the validation in
/// firestore/firestore.rules: money is integer kobo, dates are Timestamps,
/// and goals never store a saved total (it's summed from contributions).
abstract final class FirestoreMappers {
  static const _hues = <String, Color>{
    'orange': CategoryHues.orange,
    'amber': CategoryHues.amber,
    'blue': CategoryHues.blue,
    'purple': CategoryHues.purple,
    'indigo': CategoryHues.indigo,
    'pink': CategoryHues.pink,
    'teal': CategoryHues.teal,
    'brown': CategoryHues.brown,
    'slate': CategoryHues.slate,
  };

  static String hueName(Color color) => _hues.entries
      .firstWhere((e) => e.value == color, orElse: () => _hues.entries.last)
      .key;

  static Color hue(String? name) => _hues[name] ?? CategoryHues.slate;

  // Profile -----------------------------------------------------------------

  static Map<String, Object?> profile(Profile p, {int periodStartDay = 25}) => {
    'firstName': p.firstName,
    'lastName': p.lastName,
    'expectedIncomeKobo': p.expectedIncome,
    'periodStartDay': periodStartDay,
  };

  static Profile profileFrom(Map<String, dynamic> d) => Profile(
    firstName: d['firstName'] as String,
    lastName: d['lastName'] as String? ?? '',
    expectedIncome: (d['expectedIncomeKobo'] as num).toInt(),
  );

  // Categories --------------------------------------------------------------

  static Map<String, Object?> category(BudgetCategory c, int sort) => {
    'name': c.name,
    'art': c.art,
    'hue': hueName(c.color),
    'budgetKobo': c.budget,
    'isBill': c.isBill,
    'sort': sort,
  };

  static BudgetCategory categoryFrom(String id, Map<String, dynamic> d) =>
      BudgetCategory(
        id: id,
        name: d['name'] as String,
        art: d['art'] as String? ?? 'income',
        color: hue(d['hue'] as String?),
        budget: (d['budgetKobo'] as num).toInt(),
        isBill: d['isBill'] as bool? ?? false,
      );

  // Transactions ------------------------------------------------------------

  static Map<String, Object?> transaction(Txn t) => {
    'title': t.title,
    'amountKobo': t.amount,
    'kind': t.kind.name,
    'categoryId': t.categoryId,
    'date': Timestamp.fromDate(t.date),
    if (t.note != null) 'note': t.note,
    'recurring': t.recurring,
  };

  static Txn transactionFrom(String id, Map<String, dynamic> d) => Txn(
    id: id,
    title: d['title'] as String,
    amount: (d['amountKobo'] as num).toInt(),
    kind: TxnKind.values.byName(d['kind'] as String),
    categoryId: d['categoryId'] as String?,
    date: (d['date'] as Timestamp).toDate(),
    note: d['note'] as String?,
    recurring: d['recurring'] as bool? ?? false,
  );

  // Goals -------------------------------------------------------------------

  static Map<String, Object?> goal(SavingsGoal g) => {
    'name': g.name,
    'art': g.art,
    'targetKobo': g.target,
    'targetDate': Timestamp.fromDate(g.targetDate),
    'monthlyPlanKobo': g.monthlyPlan,
    'lockedUntil': g.lockedUntil == null
        ? null
        : Timestamp.fromDate(g.lockedUntil!),
  };

  static SavingsGoal goalFrom(
    String id,
    Map<String, dynamic> d,
    List<Contribution> contributions,
  ) => SavingsGoal(
    id: id,
    name: d['name'] as String,
    art: d['art'] as String? ?? 'house',
    target: (d['targetKobo'] as num).toInt(),
    targetDate: (d['targetDate'] as Timestamp).toDate(),
    monthlyPlan: (d['monthlyPlanKobo'] as num).toInt(),
    lockedUntil: (d['lockedUntil'] as Timestamp?)?.toDate(),
    contributions: contributions,
  );

  static Map<String, Object?> contribution(Contribution c) => {
    'amountKobo': c.amount,
    'date': Timestamp.fromDate(c.date),
    'label': c.label,
  };

  static Contribution contributionFrom(String id, Map<String, dynamic> d) =>
      Contribution(
        id: id,
        amount: (d['amountKobo'] as num).toInt(),
        date: (d['date'] as Timestamp).toDate(),
        label: d['label'] as String,
      );
}
