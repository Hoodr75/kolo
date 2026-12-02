import 'package:flutter/cupertino.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';

class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.category, {super.key, this.size = 36});
  final BudgetCategory? category;
  final double size;

  @override
  Widget build(BuildContext context) => IconBadge(
        icon: category?.icon ?? CupertinoIcons.arrow_down_left,
        color: category?.color ?? KoloColors.positive,
        size: size,
      );
}
