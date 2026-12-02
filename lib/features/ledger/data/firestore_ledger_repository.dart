import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/ledger/data/firestore_mappers.dart';
import 'package:kolo/features/ledger/data/ledger_repository.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';

/// Ledger data in Cloud Firestore under `users/{uid}`.
///
/// Each install signs in anonymously, so data syncs and survives a reinstall
/// on the same account without a sign-up form. A brand-new account is
/// seeded with the sample ledger so the portfolio demo has something to
/// show. Security rules (firestore/firestore.rules) keep every user to
/// their own documents and validate every write.
class FirestoreLedgerRepository implements LedgerRepository {
  FirestoreLedgerRepository({
    required FirebaseFirestore firestore,
    required this._auth,
    required this._seed,
    required this._clock,
    this.periodStartDay = 25,
  }) : _db = firestore;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final LedgerData Function() _seed;
  final DateTime Function() _clock;
  final int periodStartDay;

  /// Contribution IDs already stored. History is append-only, so only new
  /// ones are written.
  final _storedContributions = <String>{};

  /// How far back the Activity tab reads.
  static const _history = Duration(days: 120);

  Future<String> _uid() async {
    final user = _auth.currentUser ?? (await _auth.signInAnonymously()).user;
    if (user == null) throw StateError('Sign-in failed');
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Future<LedgerData> load() async {
    final uid = await _uid();
    final userRef = _user(uid);
    final userDoc = await userRef.get();
    if (!userDoc.exists) return _seedAccount(uid);

    final profile = FirestoreMappers.profileFrom((await userRef.get()).data()!);

    final categories =
        (await userRef.collection('categories').orderBy('sort').get()).docs
            .map((d) => FirestoreMappers.categoryFrom(d.id, d.data()))
            .toList();

    final since = Timestamp.fromDate(_clock().subtract(_history));
    final transactions =
        (await userRef
                .collection('transactions')
                .where('date', isGreaterThanOrEqualTo: since)
                .orderBy('date', descending: true)
                .get())
            .docs
            .map((d) => FirestoreMappers.transactionFrom(d.id, d.data()))
            .toList();

    final goals = <SavingsGoal>[];
    for (final g in (await userRef.collection('goals').get()).docs) {
      final contributions =
          (await g.reference
                  .collection('contributions')
                  .orderBy('date', descending: true)
                  .get())
              .docs
              .map((d) => FirestoreMappers.contributionFrom(d.id, d.data()))
              .toList();
      _storedContributions.addAll(contributions.map((c) => c.id));
      goals.add(FirestoreMappers.goalFrom(g.id, g.data(), contributions));
    }
    goals.sort((a, b) => a.id.compareTo(b.id));

    return LedgerData(
      profile: profile,
      categories: categories,
      transactions: transactions,
      goals: goals,
    );
  }

  /// Writes the sample ledger for a new account and returns it, so the
  /// first launch doesn't read back what it just wrote.
  ///
  /// The profile, categories and goals go first: the contribution rules
  /// read the goal (to block withdrawals while it's locked), so it must
  /// exist before its history is written. After that, transactions and each
  /// goal's history are written in parallel.
  Future<LedgerData> _seedAccount(String uid) async {
    final data = _seed();
    final userRef = _user(uid);

    final first = _db.batch()
      ..set(userRef, {
        ...FirestoreMappers.profile(
          data.profile,
          periodStartDay: periodStartDay,
        ),
        'createdAt': FieldValue.serverTimestamp(),
      });
    for (final (i, c) in data.categories.indexed) {
      first.set(
        userRef.collection('categories').doc(c.id),
        FirestoreMappers.category(c, i),
      );
    }
    for (final g in data.goals) {
      first.set(
        userRef.collection('goals').doc(g.id),
        FirestoreMappers.goal(g),
      );
    }
    await first.commit();

    final batches = <WriteBatch>[];
    for (var i = 0; i < data.transactions.length; i += 450) {
      final batch = _db.batch();
      for (final t in data.transactions.skip(i).take(450)) {
        batch.set(
          userRef.collection('transactions').doc(t.id),
          FirestoreMappers.transaction(t),
        );
      }
      batches.add(batch);
    }
    for (final g in data.goals) {
      final batch = _db.batch();
      final history = userRef
          .collection('goals')
          .doc(g.id)
          .collection('contributions');
      for (final c in g.contributions) {
        batch.set(history.doc(c.id), FirestoreMappers.contribution(c));
      }
      batches.add(batch);
      _storedContributions.addAll(g.contributions.map((c) => c.id));
    }
    await Future.wait(batches.map((b) => b.commit()));

    final since = _clock().subtract(_history);
    return data.copyWith(
      transactions: data.transactions
          .where((t) => !t.date.isBefore(since))
          .toList(),
    );
  }

  @override
  Future<void> saveTransaction(Txn txn) async {
    final uid = await _uid();
    await _user(uid)
        .collection('transactions')
        .doc(txn.id)
        .set(FirestoreMappers.transaction(txn));
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final uid = await _uid();
    await _user(uid).collection('transactions').doc(id).delete();
  }

  @override
  Future<void> saveCategory(BudgetCategory category) async {
    final uid = await _uid();
    final ref = _user(uid).collection('categories').doc(category.id);
    final existing = await ref.get();
    final sort = (existing.data()?['sort'] as num?)?.toInt() ?? 99;
    await ref.set(FirestoreMappers.category(category, sort));
  }

  @override
  Future<void> saveGoal(SavingsGoal goal) async {
    final uid = await _uid();
    final goalRef = _user(uid).collection('goals').doc(goal.id);
    await goalRef.set(FirestoreMappers.goal(goal));
    final fresh = goal.contributions
        .where((c) => !_storedContributions.contains(c.id))
        .toList();
    if (fresh.isEmpty) return;
    final batch = _db.batch();
    for (final c in fresh) {
      batch.set(
        goalRef.collection('contributions').doc(c.id),
        FirestoreMappers.contribution(c),
      );
    }
    await batch.commit();
    _storedContributions.addAll(fresh.map((c) => c.id));
  }

  @override
  Future<void> saveProfile(Profile profile) async {
    final uid = await _uid();
    await _user(uid).set(
      FirestoreMappers.profile(profile, periodStartDay: periodStartDay),
      SetOptions(merge: true),
    );
  }

  /// Deletes every document for this account, then the anonymous account
  /// itself. The next launch starts a fresh account.
  @override
  Future<void> eraseAll() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final userRef = _user(user.uid);
    Future<void> deleteAll(Query<Map<String, dynamic>> query) async {
      final docs = (await query.get()).docs;
      for (var i = 0; i < docs.length; i += 400) {
        final batch = _db.batch();
        for (final d in docs.skip(i).take(400)) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }

    for (final g in (await userRef.collection('goals').get()).docs) {
      await deleteAll(g.reference.collection('contributions'));
    }
    await deleteAll(userRef.collection('goals'));
    await deleteAll(userRef.collection('transactions'));
    await deleteAll(userRef.collection('categories'));
    await userRef.delete();
    _storedContributions.clear();
    await user.delete();
  }
}

/// Uses [primary] (Firestore) and falls back to [fallback] (local sample
/// data) for the session if the first load fails, for example offline on
/// first launch or before sign-in is enabled. The app stays usable either
/// way.
class FallbackLedgerRepository implements LedgerRepository {
  FallbackLedgerRepository(this.primary, this.fallback);

  final LedgerRepository primary;
  final LedgerRepository fallback;
  LedgerRepository? _active;

  /// True when running on local sample data instead of the cloud.
  bool get isFallback => identical(_active, fallback);

  LedgerRepository get _repo => _active ?? primary;

  @override
  Future<LedgerData> load() async {
    if (_active == null) {
      try {
        final data = await primary.load().timeout(const Duration(seconds: 30));
        _active = primary;
        return data;
      } catch (_) {
        _active = fallback;
      }
    }
    return _repo.load();
  }

  @override
  Future<void> saveTransaction(Txn txn) => _repo.saveTransaction(txn);
  @override
  Future<void> deleteTransaction(String id) => _repo.deleteTransaction(id);
  @override
  Future<void> saveCategory(BudgetCategory category) =>
      _repo.saveCategory(category);
  @override
  Future<void> saveGoal(SavingsGoal goal) => _repo.saveGoal(goal);
  @override
  Future<void> saveProfile(Profile profile) => _repo.saveProfile(profile);

  @override
  Future<void> eraseAll() async {
    await _repo.eraseAll();
    _active = null;
  }
}
