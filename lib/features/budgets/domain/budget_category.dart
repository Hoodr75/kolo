import 'package:flutter/widgets.dart';

@immutable
class BudgetCategory {
  const BudgetCategory({
    required this.id,
    required this.name,
    required this.art,
    required this.color,
    required this.budget,
    this.isBill = false,
  });

  final String id;
  final String name;

  /// Key of the 3D icon in `assets/art/`, for example `groceries`.
  final String art;
  final Color color;

  /// Budget for one budget period, in kobo.
  final int budget;

  /// Bills are fixed commitments (power, TV, internet). They are left out of
  /// the spending-pace chart so a bill on day 2 doesn't look like overspending.
  final bool isBill;

  BudgetCategory copyWith({int? budget}) => BudgetCategory(
    id: id,
    name: name,
    art: art,
    color: color,
    budget: budget ?? this.budget,
    isBill: isBill,
  );
}
