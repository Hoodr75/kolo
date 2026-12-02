import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/ledger/data/demo_seed.dart';
import 'package:kolo/features/ledger/data/firestore_ledger_repository.dart';
import 'package:kolo/features/ledger/data/firestore_mappers.dart';
import 'package:kolo/features/ledger/data/ledger_repository.dart';

void main() {
  final data = DemoSeed.build(now: DateTime(2026, 12, 9, 18), startDay: 25);

  group('FirestoreMappers', () {
    test('categories round-trip, including their hue', () {
      for (final (i, c) in data.categories.indexed) {
        final doc = FirestoreMappers.category(c, i);
        expect(doc['budgetKobo'], isA<int>());
        final back = FirestoreMappers.categoryFrom(c.id, doc);
        expect(
          (back.name, back.art, back.budget, back.isBill, back.color),
          (c.name, c.art, c.budget, c.isBill, c.color),
        );
      }
    });

    test('transactions round-trip with integer kobo and Timestamps', () {
      for (final t in data.transactions.take(30)) {
        final doc = FirestoreMappers.transaction(t);
        expect(doc['amountKobo'], isA<int>());
        expect(doc['date'], isA<Timestamp>());
        expect(doc['kind'], anyOf('expense', 'income'));
        final back = FirestoreMappers.transactionFrom(t.id, doc);
        expect(
          (back.title, back.amount, back.kind, back.categoryId, back.recurring),
          (t.title, t.amount, t.kind, t.categoryId, t.recurring),
        );
        expect(back.date.millisecondsSinceEpoch, t.date.millisecondsSinceEpoch);
      }
    });

    test('goals never store a saved total; it comes from contributions', () {
      for (final g in data.goals) {
        final doc = FirestoreMappers.goal(g);
        expect(
          doc.containsKey('savedKobo'),
          isFalse,
          reason: 'rules reject savedKobo',
        );
        final contributions = [
          for (final c in g.contributions)
            FirestoreMappers.contributionFrom(
              c.id,
              FirestoreMappers.contribution(c),
            ),
        ];
        final back = FirestoreMappers.goalFrom(g.id, doc, contributions);
        expect(back.saved, g.saved);
        expect(back.lockedUntil, g.lockedUntil);
        expect(back.target, g.target);
      }
    });

    test('profile matches the rules (periodStartDay 1-28, integer income)', () {
      final doc = FirestoreMappers.profile(data.profile, periodStartDay: 25);
      expect(doc['expectedIncomeKobo'], isA<int>());
      expect(doc['periodStartDay'], inInclusiveRange(1, 28));
      expect(
        FirestoreMappers.profileFrom(doc).firstName,
        data.profile.firstName,
      );
    });
  });

  group('FallbackLedgerRepository', () {
    test(
      'uses local sample data when the cloud fails, then stays there',
      () async {
        final repo = FallbackLedgerRepository(
          _FailingRepository(),
          DemoLedgerRepository(() => data),
        );
        final loaded = await repo.load();
        expect(loaded.transactions, isNotEmpty);
        expect(repo.isFallback, isTrue);
        await repo.saveTransaction(
          Txn(
            id: 'x',
            title: 'Test',
            amount: 100,
            kind: TxnKind.expense,
            date: DateTime(2026, 12, 9),
          ),
        );
      },
    );

    test('uses the cloud when it loads', () async {
      final cloud = DemoLedgerRepository(() => data);
      final repo = FallbackLedgerRepository(cloud, _FailingRepository());
      await repo.load();
      expect(repo.isFallback, isFalse);
    });
  });
}

class _FailingRepository implements LedgerRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<Never>.error(StateError('offline'));
}
