import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/features/budgets/domain/budget_period.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/ledger/data/demo_seed.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';

const _n = 100; // kobo per naira

void main() {
  group('BudgetPeriod', () {
    test('payday period spans month boundaries', () {
      final p = BudgetPeriod.containing(DateTime(2026, 12, 1, 9), startDay: 25);
      expect(p.start, DateTime(2026, 11, 25));
      expect(p.end, DateTime(2026, 12, 25));
      expect(p.lengthInDays, 30);
      expect(p.dayIndex(DateTime(2026, 12, 1, 23)), 6);
      expect(p.daysLeft(DateTime(2026, 12, 1)), 24);
    });

    test('starts on the start day itself', () {
      final p = BudgetPeriod.containing(DateTime(2026, 1, 25), startDay: 25);
      expect(p.start, DateTime(2026, 1, 25));
    });

    test('handles February and year ends', () {
      final p = BudgetPeriod.containing(DateTime(2027, 2, 10), startDay: 1);
      expect(p.lengthInDays, 28);
      expect(p.previous.start, DateTime(2027, 1, 1));
      expect(
        BudgetPeriod.containing(DateTime(2027, 1, 3), startDay: 25).start,
        DateTime(2026, 12, 25),
      );
    });
  });

  group('PeriodSummary', () {
    final now = DateTime(2026, 12, 9, 18); // day 15 of 30 (Nov 25 – Dec 24)
    final period = BudgetPeriod.containing(now, startDay: 25);
    const food = BudgetCategory(
      id: 'food',
      name: 'Food',
      art: 'groceries',
      color: Color(0xFF000000),
      budget: 100000 * _n,
    );
    const bills = BudgetCategory(
      id: 'bills',
      name: 'Bills',
      art: 'bills',
      color: Color(0xFF000000),
      budget: 50000 * _n,
      isBill: true,
    );

    Txn spend(String cat, int naira, DateTime d) => Txn(
      id: '$cat-$naira-${d.day}',
      title: cat,
      amount: naira * _n,
      kind: TxnKind.expense,
      categoryId: cat,
      date: d,
    );

    LedgerData ledger(List<Txn> txns) => LedgerData(
      profile: const Profile(
        firstName: 'A',
        lastName: 'B',
        expectedIncome: 400000 * _n,
      ),
      categories: const [food, bills],
      transactions: txns,
      goals: [
        SavingsGoal(
          id: 'g',
          name: 'G',
          art: 'house',
          target: 1000000 * _n,
          targetDate: DateTime(2027, 12),
          monthlyPlan: 100000 * _n,
          contributions: const [],
        ),
      ],
    );

    test('safe to spend = income − savings − bills − everyday spending', () {
      final s = PeriodSummary.of(
        ledger([
          spend('food', 30000, DateTime(2026, 11, 28)),
          spend('bills', 20000, DateTime(2026, 11, 26)),
        ]),
        period,
        now,
      );
      // 400k − 100k savings − 50k bills (budget, not yet fully paid) − 30k.
      expect(s.safeToSpend, 220000 * _n);
      expect(s.daysLeft, 16);
      expect(s.perDay, 220000 * _n ~/ 16);
      expect(
        s.everydaySpent,
        30000 * _n,
        reason: 'bills are excluded from pace',
      );
    });

    test('bills paid over budget count at what was paid', () {
      final s = PeriodSummary.of(
        ledger([spend('bills', 70000, DateTime(2026, 11, 26))]),
        period,
        now,
      );
      expect(s.billsCommitted, 70000 * _n);
    });

    test('flags categories by pace, with words not just colour', () {
      // Half the period has passed; 70% of the food budget is spent.
      final atRisk = PeriodSummary.of(
        ledger([spend('food', 70000, DateTime(2026, 12, 1))]),
        period,
        now,
      );
      expect(atRisk.categories.first.status, PaceStatus.atRisk);

      final over = PeriodSummary.of(
        ledger([spend('food', 120000, DateTime(2026, 12, 1))]),
        period,
        now,
      );
      expect(over.categories.first.status, PaceStatus.over);
      expect(over.needingAttention.single.category.id, 'food');

      final fine = PeriodSummary.of(
        ledger([spend('food', 40000, DateTime(2026, 12, 1))]),
        period,
        now,
      );
      expect(fine.categories.first.status, PaceStatus.onTrack);
    });

    test('compares with the previous period at the same day', () {
      final s = PeriodSummary.of(
        ledger([
          spend('food', 30000, DateTime(2026, 12, 1)),
          spend('food', 45000, DateTime(2026, 11, 1)), // last period, by day 15
          spend(
            'food',
            99000,
            DateTime(2026, 11, 20),
          ), // last period, after day 15
        ]),
        period,
        now,
      );
      expect(s.changeVersusPrevious, -15000 * _n);
      expect(s.paceSentence(), '₦15,000 less than this time last period.');
    });
  });

  test('demo seed is deterministic and stays in the past', () {
    final now = DateTime(2026, 12, 1, 9, 30);
    final a = DemoSeed.build(now: now, startDay: 25);
    final b = DemoSeed.build(now: now, startDay: 25);
    expect(a.transactions.map((t) => t.id), b.transactions.map((t) => t.id));
    expect(a.transactions.every((t) => !t.date.isAfter(now)), isTrue);
    expect(a.goals.every((g) => g.saved > 0), isTrue);
  });

  test('demo goals show both states: three on track, the laptop behind', () {
    for (final now in [
      DateTime(2026, 12, 1, 9),
      DateTime(2026, 12, 20, 9),
      DateTime(2027, 3, 26, 9),
    ]) {
      final goals = DemoSeed.build(now: now, startDay: 25).goals;
      final onTrack = {for (final g in goals) g.id: g.isOnTrack(now)};
      expect(onTrack, {
        'rent': true,
        'emergency': true,
        'mum60': true,
        'laptop': false,
      }, reason: 'as of $now');
    }
  });

  group('groupByDay', () {
    test('groups newest first', () {
      final groups = groupByDay([
        Txn(
          id: '1',
          title: 'a',
          amount: 1,
          kind: TxnKind.expense,
          date: DateTime(2026, 1, 1, 9),
        ),
        Txn(
          id: '2',
          title: 'b',
          amount: 1,
          kind: TxnKind.expense,
          date: DateTime(2026, 1, 2, 9),
        ),
        Txn(
          id: '3',
          title: 'c',
          amount: 1,
          kind: TxnKind.expense,
          date: DateTime(2026, 1, 1, 20),
        ),
      ]);
      expect(groups.map((g) => g.$1), [
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 1),
      ]);
      expect(groups.last.$2.length, 2);
      expect(
        Dates.dayHeader(DateTime(2026, 1, 2), DateTime(2026, 1, 2, 12)),
        'Today',
      );
    });
  });
}
