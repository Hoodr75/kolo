import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/art.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/kolo_vessel.dart';

/// Hero tag shared by every kolo of a goal, so it flies into the detail page.
String goalVesselTag(String goalId) => 'goal-vessel-$goalId';

/// A compact, raised goal card: the kolo, the goal's own 3D icon, the name
/// and how full it is.
class GoalTile extends ConsumerWidget {
  const GoalTile({
    super.key,
    required this.goal,
    required this.now,
    this.onTap,
    this.width,
    this.showStatus = false,
  });

  final SavingsGoal goal;
  final DateTime now;
  final VoidCallback? onTap;

  /// Fixed width in a carousel; null fills the grid cell.
  final double? width;

  /// Adds "On track" or "Behind" under the amounts.
  final bool showStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final percent = (goal.progress * 100).round();
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final locked = goal.isLocked(now);

    return SizedBox(
      width: width,
      child: KoloCard(
        elevated: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        onTap: onTap,
        semanticLabel:
            '${goal.name}, $percent percent saved, '
            '${hidden ? 'amounts hidden' : '${Money.spoken(goal.saved)} of ${Money.spoken(goal.target)}'}'
            '${locked ? ', locked' : ''}',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hero(
                    tag: goalVesselTag(goal.id),
                    child: KoloVessel(progress: goal.progress, size: 50),
                  ),
                  const Spacer(),
                  Art(goal.art, size: 30),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KoloType.callout.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (locked) ...[
                    const SizedBox(width: 4),
                    Icon(CupertinoIcons.lock_fill, size: 12, color: secondary),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text('$percent%', style: KoloType.title2),
              const SizedBox(height: 2),
              Text(
                '${amountLabel(ref, goal.saved, short: true)} of ${amountLabel(ref, goal.target, short: true)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KoloType.footnote.copyWith(
                  color: secondary,
                  fontFeatures: KoloType.tabular,
                ),
              ),
              if (showStatus) ...[
                const Spacer(),
                const SizedBox(height: 12),
                _Status(goal: goal, now: now),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.goal, required this.now});
  final SavingsGoal goal;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final good = goal.isComplete || goal.isOnTrack(now);
    final color = context.resolve(
      good ? KoloColors.positive : KoloColors.caution,
    );
    return Row(
      children: [
        Icon(
          goal.isComplete
              ? CupertinoIcons.star_fill
              : good
              ? CupertinoIcons.checkmark_circle_fill
              : CupertinoIcons.exclamationmark_circle_fill,
          size: 14,
          color: color,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            goal.isComplete ? 'Done' : (good ? 'On track' : 'Behind'),
            style: KoloType.footnote.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
