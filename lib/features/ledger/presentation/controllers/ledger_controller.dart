import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/budgets/domain/budget_period.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/ledger/data/ledger_repository.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';

/// Ledger state with optimistic updates: the UI changes at once, and if the
/// repository write fails the previous state is restored and the error
/// rethrown for the caller to show.
class LedgerController extends AsyncNotifier<LedgerData> {
  @override
  Future<LedgerData> build() => ref.read(ledgerRepositoryProvider).load();

  Future<void> _mutate(
    LedgerData Function(LedgerData data) change,
    Future<void> Function(LedgerData updated) persist,
  ) async {
    final before = state.value;
    if (before == null) return;
    final after = change(before);
    state = AsyncData(after);
    try {
      await persist(after);
    } catch (_) {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    }
  }

  Future<void> addTransaction(Txn txn) => _mutate(
        (d) => d.copyWith(
          transactions: [txn, ...d.transactions]
            ..sort((a, b) => b.date.compareTo(a.date)),
        ),
        (_) => ref.read(ledgerRepositoryProvider).saveTransaction(txn),
      );

  Future<void> deleteTransaction(Txn txn) => _mutate(
        (d) => d.copyWith(
            transactions: [for (final t in d.transactions) if (t.id != txn.id) t]),
        (_) => ref.read(ledgerRepositoryProvider).deleteTransaction(txn.id),
      );

  Future<void> recategorise(Txn txn, String categoryId) {
    final updated = txn.copyWith(categoryId: categoryId);
    return _mutate(
      (d) => d.copyWith(transactions: [
        for (final t in d.transactions) t.id == txn.id ? updated : t
      ]),
      (_) => ref.read(ledgerRepositoryProvider).saveTransaction(updated),
    );
  }

  Future<void> setBudget(String categoryId, int amount) async {
    final category = state.value?.category(categoryId);
    if (category == null) return;
    final updated = category.copyWith(budget: amount);
    await _mutate(
      (d) => d.copyWith(categories: [
        for (final c in d.categories) c.id == categoryId ? updated : c
      ]),
      (_) => ref.read(ledgerRepositoryProvider).saveCategory(updated),
    );
  }

  Future<void> setExpectedIncome(int amount) async {
    final profile = state.value?.profile.copyWith(expectedIncome: amount);
    if (profile == null) return;
    await _mutate(
      (d) => d.copyWith(profile: profile),
      (_) => ref.read(ledgerRepositoryProvider).saveProfile(profile),
    );
  }

  Future<void> saveGoal(SavingsGoal goal) => _mutate(
        (d) {
          final exists = d.goals.any((g) => g.id == goal.id);
          return d.copyWith(
            goals: exists
                ? [for (final g in d.goals) g.id == goal.id ? goal : g]
                : [...d.goals, goal],
          );
        },
        (_) => ref.read(ledgerRepositoryProvider).saveGoal(goal),
      );

  /// Positive [amount] adds money; negative withdraws.
  Future<void> contribute(String goalId, int amount, String label) async {
    final goal = state.value?.goal(goalId);
    if (goal == null) return;
    final now = ref.read(clockProvider)();
    final contribution = Contribution(
      id: 'c-${now.microsecondsSinceEpoch}',
      amount: amount,
      date: now,
      label: label,
    );
    await saveGoal(
        goal.copyWith(contributions: [contribution, ...goal.contributions]));
  }

  Future<void> breakLock(String goalId) async {
    final goal = state.value?.goal(goalId);
    if (goal == null) return;
    await saveGoal(goal.copyWith(clearLock: true));
  }
}

final ledgerProvider =
    AsyncNotifierProvider<LedgerController, LedgerData>(LedgerController.new);

/// The budget period that contains today.
final currentPeriodProvider = Provider<BudgetPeriod>((ref) {
  final startDay =
      ref.watch(preferencesProvider.select((p) => p.periodStartDay));
  return BudgetPeriod.containing(ref.watch(clockProvider)(), startDay: startDay);
});

/// Summary of the current period, or null while data loads.
final currentSummaryProvider = Provider<PeriodSummary?>((ref) {
  final data = ref.watch(ledgerProvider).value;
  if (data == null) return null;
  return PeriodSummary.of(
    data,
    ref.watch(currentPeriodProvider),
    ref.watch(clockProvider)(),
  );
});
