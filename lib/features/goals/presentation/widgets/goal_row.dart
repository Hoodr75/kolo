import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/kolo_vessel.dart';
import 'package:kolo/shared/widgets/row_group.dart';

class GoalRow extends ConsumerWidget {
  const GoalRow({
    super.key,
    required this.goal,
    required this.now,
    this.onTap,
    this.vesselSize = 34,
  });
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
      semanticLabel:
          '${goal.name}, $percent percent, $spoken'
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
                      Icon(
                        CupertinoIcons.lock_fill,
                        size: 14,
                        color: secondary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${amountLabel(ref, goal.saved)} of ${amountLabel(ref, goal.target)}',
                  style: KoloType.footnote.copyWith(
                    color: secondary,
                    fontFeatures: KoloType.tabular,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$percent%',
            style: KoloType.headline.copyWith(fontFeatures: KoloType.tabular),
          ),
          if (onTap != null) const RowChevron(),
        ],
      ),
    );
  }
}
