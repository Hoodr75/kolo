import 'package:flutter/widgets.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/shared/widgets/art.dart';

/// The category's 3D icon. Income (no category) shows the naira coin.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.category, {super.key, this.size = 40});
  final BudgetCategory? category;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Art(category?.art ?? 'income', size: size);
}
