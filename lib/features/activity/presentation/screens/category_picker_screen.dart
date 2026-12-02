import 'package:flutter/cupertino.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/features/budgets/presentation/widgets/category_badge.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// A list of categories with a check mark on the current one.
class CategoryPickerScreen extends StatelessWidget {
  const CategoryPickerScreen({super.key, required this.categories, this.selectedId});
  final List<BudgetCategory> categories;
  final String? selectedId;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
        backgroundColor: KoloColors.background,
        navigationBar: const CupertinoNavigationBar(middle: Text('Category')),
        child: SafeArea(
          child: ListView(
            children: [
              CupertinoListSection.insetGrouped(
                backgroundColor: KoloColors.background,
                children: [
                  for (final c in categories)
                    CupertinoListTile(
                      leading: CategoryBadge(c, size: 28),
                      title: Text(c.name),
                      trailing: c.id == selectedId
                          ? Icon(CupertinoIcons.checkmark_alt,
                              color: context.resolve(KoloColors.clay))
                          : null,
                      onTap: () => Navigator.of(context).pop(c.id),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
}
