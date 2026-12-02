import 'package:flutter/cupertino.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/features/budgets/presentation/widgets/category_badge.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/row_group.dart';

class TransactionRow extends ConsumerWidget {
  const TransactionRow({
    super.key,
    required this.txn,
    required this.category,
    this.onTap,
    this.showDate = false,
    this.customActions,
  });

  final Txn txn;
  final BudgetCategory? category;
  final VoidCallback? onTap;
  final bool showDate;
  final Map<CustomSemanticsAction, VoidCallback>? customActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final when = showDate
        ? '${Dates.short(txn.date)}, ${Dates.time(txn.date)}'
        : Dates.time(txn.date);
    final kindLabel = txn.isExpense ? (category?.name ?? 'Spending') : 'Income';
    final subtitle = showDate ? '$kindLabel · $when' : kindLabel;
    final amount = AmountText(
      txn.signedAmount,
      signed: true,
      color: txn.isExpense ? null : KoloColors.positive,
    );
    final stacked = context.isAccessibilityText;

    final spoken = hidden ? 'amount hidden' : Money.spoken(txn.amount);
    return TapRow(
      onTap: onTap,
      customActions: customActions,
      semanticLabel:
          '${txn.title}, ${txn.isExpense ? 'spent' : 'received'} $spoken, $kindLabel, $when',
      child: Row(
        children: [
          CategoryBadge(txn.isExpense ? category : null, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  txn.title,
                  style: KoloType.callout.copyWith(fontWeight: FontWeight.w500),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: KoloType.footnote.copyWith(color: secondary),
                ),
                if (stacked) ...[const SizedBox(height: 4), amount],
              ],
            ),
          ),
          if (!stacked) ...[const SizedBox(width: KoloSpace.s), amount],
        ],
      ),
    );
  }
}
