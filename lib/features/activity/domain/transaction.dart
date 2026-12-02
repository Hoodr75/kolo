
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:kolo/core/dates/dates.dart';

/// All money values are integer kobo.

enum TxnKind { expense, income }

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

/// Transactions grouped by calendar day, newest first.
List<(DateTime, List<Txn>)> groupByDay(Iterable<Txn> transactions) {
  final groups = <DateTime, List<Txn>>{};
  for (final t in transactions) {
    (groups[Dates.dateOnly(t.date)] ??= []).add(t);
  }
  final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final d in days) (d, groups[d]!)];
}
