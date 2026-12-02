import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';

/// "On track for June 2027" or "Needs ₦126,250 a month", with an icon.
class GoalStatusLine extends ConsumerWidget {
  const GoalStatusLine({super.key, required this.goal, required this.now});
  final SavingsGoal goal;
  final DateTime now;

  String get text {
    if (goal.isComplete) return 'Goal reached';
    if (goal.isOnTrack(now)) {
      return 'On track for ${Dates.monthYear(goal.targetDate)}';
    }
    return 'Needs ${Money.format(goal.neededPerMonth(now))} a month to finish on time';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final good = goal.isComplete || goal.isOnTrack(now);
    final color = context.resolve(
      good ? KoloColors.positive : KoloColors.caution,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          goal.isComplete
              ? CupertinoIcons.star_fill
              : good
              ? CupertinoIcons.checkmark_circle_fill
              : CupertinoIcons.exclamationmark_circle_fill,
          size: 15,
          color: color,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            good
                ? text
                : 'Needs ${amountLabel(ref, goal.neededPerMonth(now))} a month to finish on time',
            style: KoloType.footnote.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontFeatures: KoloType.tabular,
            ),
          ),
        ),
      ],
    );
  }
}
