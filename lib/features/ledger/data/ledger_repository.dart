import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/ledger/data/demo_seed.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';

/// The boundary between the app and wherever ledger data lives.
///
/// Today [DemoLedgerRepository] serves generated sample data from memory.
/// The production implementation, `FirestoreLedgerRepository`, will read and
/// write `users/{uid}/...` in Cloud Firestore with Firebase Auth and App
/// Check. It replaces this class without UI changes. See
/// docs/ARCHITECTURE.md and firestore/firestore.rules.
abstract interface class LedgerRepository {
  Future<LedgerData> load();
  Future<void> saveTransaction(Txn txn);
  Future<void> deleteTransaction(String id);
  Future<void> saveCategory(BudgetCategory category);
  Future<void> saveGoal(SavingsGoal goal);
  Future<void> saveProfile(Profile profile);
  Future<void> eraseAll();
}

class DemoLedgerRepository implements LedgerRepository {
  DemoLedgerRepository(this._seed);

  final LedgerData Function() _seed;
  LedgerData? _data;

  static const _latency = Duration(milliseconds: 350);
  static const _writeLatency = Duration(milliseconds: 120);

  @override
  Future<LedgerData> load() async {
    await Future<void>.delayed(_latency);
    return _data ??= _seed();
  }

  Future<void> _write(LedgerData Function(LedgerData) change) async {
    await Future<void>.delayed(_writeLatency);
    _data = change(_data ?? _seed());
  }

  @override
  Future<void> saveTransaction(Txn txn) => _write((d) {
    final list = [
      for (final t in d.transactions)
        if (t.id != txn.id) t,
      txn,
    ]..sort((a, b) => b.date.compareTo(a.date));
    return d.copyWith(transactions: list);
  });

  @override
  Future<void> deleteTransaction(String id) => _write(
    (d) => d.copyWith(
      transactions: [
        for (final t in d.transactions)
          if (t.id != id) t,
      ],
    ),
  );

  @override
  Future<void> saveCategory(BudgetCategory category) => _write(
    (d) => d.copyWith(
      categories: [
        for (final c in d.categories) c.id == category.id ? category : c,
      ],
    ),
  );

  @override
  Future<void> saveGoal(SavingsGoal goal) => _write((d) {
    final exists = d.goals.any((g) => g.id == goal.id);
    return d.copyWith(
      goals: exists
          ? [for (final g in d.goals) g.id == goal.id ? goal : g]
          : [...d.goals, goal],
    );
  });

  @override
  Future<void> saveProfile(Profile profile) =>
      _write((d) => d.copyWith(profile: profile));

  @override
  Future<void> eraseAll() async {
    _data = null;
  }
}

/// Replace with the Firestore-backed implementation when the backend exists.
final ledgerRepositoryProvider = Provider<LedgerRepository>((ref) {
  final clock = ref.read(clockProvider);
  final prefs = ref.read(sharedPreferencesProvider);
  return DemoLedgerRepository(
    () => DemoSeed.build(
      now: clock(),
      startDay: prefs.getInt(PrefKeys.periodStartDay) ?? 25,
    ),
  );
});
