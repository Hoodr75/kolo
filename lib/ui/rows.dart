import 'package:flutter/cupertino.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/insights.dart';
import '../state/preferences.dart';
import 'amount_text.dart';
import 'components.dart';
import 'kolo_vessel.dart';

/// Grouped rows in a rounded card with inset separators.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children, this.separatorInset = 64});
  final List<Widget> children;
  final double separatorInset;

  @override
  Widget build(BuildContext context) {
    final separator = context.resolve(KoloColors.separator);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.resolve(KoloColors.surface),
        borderRadius: KoloSpace.cardRadius,
      ),
      child: ClipRRect(
        borderRadius: KoloSpace.cardRadius,
        child: Column(
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: separatorInset),
                  child: Container(height: 0.5, color: separator),
                ),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// A tappable row with the system-style pressed highlight.
class TapRow extends StatefulWidget {
  const TapRow({super.key, required this.child, this.onTap, this.semanticLabel, this.customActions});
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Map<CustomSemanticsAction, VoidCallback>? customActions;

  @override
  State<TapRow> createState() => _TapRowState();
}

class _TapRowState extends State<TapRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      color: _down ? context.resolve(CupertinoColors.systemFill) : null,
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: KoloSpace.l, vertical: KoloSpace.m),
      child: widget.child,
    );
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      customSemanticsActions: widget.customActions,
      child: widget.onTap == null
          ? row
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => setState(() => _down = true),
              onTapCancel: () => setState(() => _down = false),
              onTapUp: (_) => setState(() => _down = false),
              onTap: widget.onTap,
              child: row,
            ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: KoloSpace.s),
        child: Icon(CupertinoIcons.chevron_right,
            size: 16, color: context.resolve(CupertinoColors.tertiaryLabel)),
      );
}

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
    final subtitle = '$kindLabel · $when';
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
          CategoryBadge(txn.isExpense ? category : null, size: 40),
          const SizedBox(width: KoloSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(txn.title, style: KoloType.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(subtitle, style: KoloType.footnote.copyWith(color: secondary)),
                if (stacked) ...[const SizedBox(height: 4), amount],
              ],
            ),
          ),
          if (!stacked) ...[const SizedBox(width: KoloSpace.s), amount],
          if (onTap != null) const _Chevron(),
        ],
      ),
    );
  }
}

class CategoryProgressRow extends ConsumerWidget {
  const CategoryProgressRow({super.key, required this.progress, this.onTap});
  final CategoryProgress progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = progress;
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final over = p.left < 0;
    final status = p.status;
    final amountWord = over ? 'over' : 'left';
    final spoken = hidden
        ? 'amounts hidden'
        : '${Money.spoken(p.left.abs())} $amountWord of ${Money.spoken(p.budget)}';

    return TapRow(
      onTap: onTap,
      semanticLabel: '${p.category.name}, ${status.label}, $spoken',
      child: Row(
        children: [
          CategoryBadge(p.category, size: 40),
          const SizedBox(width: KoloSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.category.name, style: KoloType.headline),
                const SizedBox(height: 6),
                PaceBar(
                  value: p.ratio,
                  color: StatusLabel.colorFor(status) == KoloColors.secondaryLabel
                      ? p.category.color
                      : StatusLabel.colorFor(status),
                  marker: p.category.isBill ? null : p.elapsed,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: KoloSpace.m,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusLabel(status),
                    Text.rich(
                      TextSpan(
                        style: KoloType.footnote.copyWith(color: secondary),
                        children: [
                          TextSpan(
                            text: amountLabel(ref, p.left.abs()),
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: context.resolve(KoloColors.label)),
                          ),
                          TextSpan(text: ' $amountWord of '),
                          TextSpan(text: amountLabel(ref, p.budget)),
                        ],
                      ),
                      style: const TextStyle(fontFeatures: KoloType.tabular),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onTap != null) const _Chevron(),
        ],
      ),
    );
  }
}

class GoalRow extends ConsumerWidget {
  const GoalRow({super.key, required this.goal, required this.now, this.onTap, this.vesselSize = 34});
  final SavingsGoal goal;
  final DateTime now;
  final VoidCallback? onTap;
  final double vesselSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final percent = (goal.progress * 100).round();
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final spoken = hidden
        ? 'amounts hidden'
        : '${Money.spoken(goal.saved)} saved of ${Money.spoken(goal.target)}';
    return TapRow(
      onTap: onTap,
      semanticLabel: '${goal.name}, $percent percent, $spoken'
          '${goal.isLocked(now) ? ', locked' : ''}',
      child: Row(
        children: [
          KoloVessel(progress: goal.progress, size: vesselSize),
          const SizedBox(width: KoloSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(goal.name, style: KoloType.headline)),
                    if (goal.isLocked(now)) ...[
                      const SizedBox(width: 6),
                      Icon(CupertinoIcons.lock_fill, size: 14, color: secondary),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${amountLabel(ref, goal.saved)} of ${amountLabel(ref, goal.target)}',
                  style: KoloType.footnote.copyWith(color: secondary, fontFeatures: KoloType.tabular),
                ),
              ],
            ),
          ),
          Text('$percent%', style: KoloType.headline.copyWith(fontFeatures: KoloType.tabular)),
          if (onTap != null) const _Chevron(),
        ],
      ),
    );
  }
}
