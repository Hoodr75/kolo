import 'dart:math';

import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/features/budgets/domain/budget_period.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// Builds realistic sample data relative to "now", so the demo always looks
/// current. Output is deterministic for a given period, so the numbers don't
/// jump between launches.
///
/// Everything here is fictional: the person, employer and amounts.
abstract final class DemoSeed {
  static const _naira = 100; // kobo per naira

  static final categories = <BudgetCategory>[
    const BudgetCategory(
      id: 'groceries',
      name: 'Groceries',
      art: 'groceries',
      color: CategoryHues.orange,
      budget: 120000 * _naira,
    ),
    const BudgetCategory(
      id: 'eating_out',
      name: 'Eating out',
      art: 'eating_out',
      color: CategoryHues.brown,
      budget: 40000 * _naira,
    ),
    const BudgetCategory(
      id: 'transport',
      name: 'Transport',
      art: 'transport',
      color: CategoryHues.blue,
      budget: 70000 * _naira,
    ),
    const BudgetCategory(
      id: 'data',
      name: 'Data & airtime',
      art: 'data',
      color: CategoryHues.indigo,
      budget: 20000 * _naira,
    ),
    const BudgetCategory(
      id: 'shopping',
      name: 'Shopping',
      art: 'shopping',
      color: CategoryHues.amber,
      budget: 50000 * _naira,
    ),
    const BudgetCategory(
      id: 'entertainment',
      name: 'Entertainment',
      art: 'entertainment',
      color: CategoryHues.pink,
      budget: 25000 * _naira,
    ),
    const BudgetCategory(
      id: 'health',
      name: 'Health',
      art: 'health',
      color: CategoryHues.teal,
      budget: 20000 * _naira,
    ),
    const BudgetCategory(
      id: 'family',
      name: 'Family & giving',
      art: 'family',
      color: CategoryHues.slate,
      budget: 60000 * _naira,
    ),
    const BudgetCategory(
      id: 'bills',
      name: 'Bills & utilities',
      art: 'bills',
      color: CategoryHues.purple,
      budget: 80000 * _naira,
      isBill: true,
    ),
  ];

  static const _merchants = <String, List<String>>{
    'groceries': [
      'Shoprite Lekki',
      'Spar Ikeja City Mall',
      'Market Square',
      'Justrite Superstore',
      'Mile 12 Market',
    ],
    'eating_out': [
      'Chicken Republic',
      'Suya Spot',
      'The Place',
      "Domino's Pizza",
      'Kilimanjaro',
      'Cold Stone Creamery',
    ],
    'transport': [
      'Bolt',
      'Uber',
      'TotalEnergies Admiralty Way',
      'Lagos BRT Cowry card',
      'LagRide',
    ],
    'data': ['MTN data bundle', 'Airtel airtime', 'Glo data bundle'],
    'shopping': ['Jumia', 'Konga', 'Balogun Market', 'Ikeja City Mall'],
    'entertainment': ['Filmhouse IMAX', 'Genesis Cinemas', 'Showmax'],
    'health': ['MedPlus Pharmacy', 'HealthPlus Pharmacy'],
    'family': ['Transfer to Mum', 'School fees support', 'Wedding gift'],
  };

  /// Probability of a purchase on a given day, and how fast the category is
  /// spending relative to its budget (above 1.0 trends over budget).
  static const _behaviour = <String, (double, double)>{
    'groceries': (0.35, 0.92),
    'eating_out': (0.40, 1.22),
    'transport': (0.75, 1.06),
    'data': (0.14, 0.80),
    'shopping': (0.12, 0.70),
    'entertainment': (0.10, 0.80),
    'health': (0.06, 0.50),
    'family': (0.08, 0.90),
  };

  /// (title, amount in naira, day offset from period start).
  static const _bills = <(String, int, int)>[
    ('Ikeja Electric prepaid', 25000, 2),
    ('DStv Compact', 19000, 5),
    ('Spectranet 4G', 20000, 7),
    ('LAWMA waste bill', 3000, 11),
    ('Water vendor', 6000, 13),
  ];

  static const salary = 850000 * _naira;

  static LedgerData build({required DateTime now, required int startDay}) {
    final current = BudgetPeriod.containing(now, startDay: startDay);
    final periods = [current.previous.previous, current.previous, current];
    final txns = <Txn>[for (final p in periods) ..._transactionsFor(p, now)]
      ..sort((a, b) => b.date.compareTo(a.date));

    return LedgerData(
      profile: const Profile(
        firstName: 'Ada',
        lastName: 'Obi',
        expectedIncome: salary,
      ),
      categories: categories,
      transactions: txns,
      goals: _goals(now, startDay),
    );
  }

  static List<Txn> _transactionsFor(BudgetPeriod period, DateTime now) {
    final seed =
        period.start.year * 10000 + period.start.month * 100 + period.start.day;
    final out = <Txn>[];
    var n = 0;
    String id() => 'demo-$seed-${n++}';

    DateTime? at(int dayOffset, Random r) {
      final day = period.start.add(Duration(days: dayOffset));
      final time = DateTime(
        day.year,
        day.month,
        day.day,
        8 + r.nextInt(13),
        r.nextInt(60),
      );
      if (time.isAfter(now)) return null;
      return time;
    }

    final r = Random(seed);

    // Income.
    final payday = at(0, r);
    if (payday != null) {
      out.add(
        Txn(
          id: id(),
          title: 'Salary · Brightpath Ltd',
          amount: salary,
          kind: TxnKind.income,
          date: payday,
          recurring: true,
        ),
      );
    }
    if (period.end.isBefore(now)) {
      final freelance = at(13, r);
      if (freelance != null) {
        out.add(
          Txn(
            id: id(),
            title: 'Design retainer',
            amount: 120000 * _naira,
            kind: TxnKind.income,
            date: freelance,
            note: 'Logo refresh for a client',
          ),
        );
      }
    }

    // Bills.
    for (final (title, naira, offset) in _bills) {
      final date = at(offset, r);
      if (date == null) continue;
      out.add(
        Txn(
          id: id(),
          title: title,
          amount: naira * _naira,
          kind: TxnKind.expense,
          categoryId: 'bills',
          date: date,
          recurring: true,
        ),
      );
    }

    // Everyday spending.
    for (final (index, category) in categories.indexed) {
      if (category.isBill) continue;
      final (probability, pace) = _behaviour[category.id]!;
      final merchants = _merchants[category.id]!;
      final perDay = category.budget / period.lengthInDays * pace;
      // String.hashCode differs between platforms; the index is stable.
      final cr = Random(seed * 31 + index);
      for (var d = 0; d < period.lengthInDays; d++) {
        if (cr.nextDouble() > probability) continue;
        final date = at(d, cr);
        if (date == null) continue;
        final raw = perDay / probability * (0.55 + cr.nextDouble() * 0.9);
        // Round to the nearest ₦50, minimum ₦200.
        final amount = max(20000, (raw / 5000).round() * 5000);
        out.add(
          Txn(
            id: id(),
            title: merchants[cr.nextInt(merchants.length)],
            amount: amount,
            kind: TxnKind.expense,
            categoryId: category.id,
            date: date,
          ),
        );
      }
    }
    return out;
  }

  static List<SavingsGoal> _goals(DateTime now, int startDay) {
    List<Contribution> history(
      String goalId,
      int monthly,
      int months, {
      List<(int, int, String)> extras = const [],
    }) {
      final out = <Contribution>[];
      for (var i = months - 1; i >= 0; i--) {
        final date = DateTime(now.year, now.month - i, startDay + 1, 9);
        if (date.isAfter(now)) continue;
        out.add(
          Contribution(
            id: '$goalId-plan-$i',
            amount: monthly,
            date: date,
            label: 'Monthly plan',
          ),
        );
      }
      for (final (monthsAgo, naira, label) in extras) {
        out.add(
          Contribution(
            id: '$goalId-extra-$monthsAgo-$label',
            amount: naira * _naira,
            date: DateTime(now.year, now.month - monthsAgo, 9, 18),
            label: label,
          ),
        );
      }
      out.sort((a, b) => b.date.compareTo(a.date));
      return out;
    }

    DateTime monthsAhead(int m) => DateTime(now.year, now.month + m, 1);

    return [
      SavingsGoal(
        id: 'rent',
        name: 'Rent, ${monthsAhead(7).year}',
        art: 'house',
        target: 2400000 * _naira,
        targetDate: monthsAhead(7),
        monthlyPlan: 200000 * _naira,
        lockedUntil: monthsAhead(7),
        contributions: history(
          'rent',
          200000 * _naira,
          6,
          extras: [(2, 250000, 'Bonus top-up')],
        ),
      ),
      SavingsGoal(
        id: 'emergency',
        name: 'Emergency fund',
        art: 'shield',
        target: 1500000 * _naira,
        targetDate: monthsAhead(18),
        monthlyPlan: 60000 * _naira,
        contributions: history(
          'emergency',
          60000 * _naira,
          12,
          extras: [(4, -45000, 'Car repair'), (1, 65000, 'Top-up')],
        ),
      ),
      SavingsGoal(
        id: 'mum60',
        name: "Mum's 60th",
        art: 'gift',
        target: 400000 * _naira,
        targetDate: monthsAhead(6),
        monthlyPlan: 25000 * _naira,
        contributions: history(
          'mum60',
          25000 * _naira,
          10,
          extras: [(3, 60000, 'Top-up')],
        ),
      ),
      SavingsGoal(
        id: 'laptop',
        name: 'New laptop',
        art: 'laptop',
        target: 1200000 * _naira,
        targetDate: monthsAhead(8),
        monthlyPlan: 30000 * _naira,
        contributions: history(
          'laptop',
          30000 * _naira,
          5,
          extras: [(1, 40000, 'Top-up')],
        ),
      ),
    ];
  }
}
