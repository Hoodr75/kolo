import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/ledger.dart';
import '../../state/providers.dart';
import '../../ui/amount_text.dart';
import '../../ui/components.dart';
import '../../ui/kolo_vessel.dart';
import '../../ui/page.dart';
import '../../ui/sheet.dart';
import 'goal_detail_screen.dart';
import 'goal_sheets.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(ledgerProvider).value;
    final now = ref.watch(clockProvider)();
    final period = ref.watch(currentPeriodProvider);

    void newGoal() => presentSheet<void>(context, (c) => NewGoalSheet(controller: c));

    if (data == null) {
      return LargeTitlePage(
        title: 'Goals',
        children: const [Center(child: CupertinoActivityIndicator())],
      );
    }

    final total = data.goals.fold(0, (s, g) => s + g.saved);
    final thisPeriod = data.goals
        .expand((g) => g.contributions)
        .where((c) => period.contains(c.date))
        .fold(0, (s, c) => s + c.amount);
    final secondary = context.resolve(KoloColors.secondaryLabel);

    return LargeTitlePage(
      title: 'Goals',
      trailing: BarIconButton(icon: CupertinoIcons.add, label: 'New goal', onPressed: newGoal),
      onRefresh: () => ref.refresh(ledgerProvider.future),
      children: [
        KoloCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total saved', style: KoloType.subheadline.copyWith(color: secondary)),
              const SizedBox(height: 2),
              AmountText(total, style: KoloType.title1, semanticPrefix: 'Total saved '),
              const SizedBox(height: KoloSpace.xs),
              Wrap(
                children: [
                  AmountText(thisPeriod,
                      signed: true,
                      color: thisPeriod >= 0 ? KoloColors.positive : KoloColors.negative,
                      style: KoloType.subheadline.copyWith(fontWeight: FontWeight.w600)),
                  Text(' this period · ${data.goals.length} goals',
                      style: KoloType.subheadline.copyWith(color: secondary)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: KoloSpace.l),
        if (data.goals.isEmpty)
          EmptyState(
            icon: CupertinoIcons.flag,
            title: 'Start your first goal',
            message: 'Rent, an emergency fund, a trip home. Kolo shows how much to put '
                'aside each month to get there.',
            action: CupertinoButton.filled(onPressed: newGoal, child: const Text('New Goal')),
          )
        else
          for (final g in data.goals) ...[
            _GoalCard(goal: g, now: now),
            const SizedBox(height: KoloSpace.m),
          ],
      ],
    );
  }
}

class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal, required this.now});
  final SavingsGoal goal;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final percent = (goal.progress * 100).round();
    final status = GoalStatusLine(goal: goal, now: now);

    return KoloCard(
      onTap: () => Navigator.of(context).push(
          CupertinoPageRoute<void>(builder: (_) => GoalDetailScreen(goalId: goal.id))),
      semanticLabel: '${goal.name}, $percent percent saved. ${status.text}'
          '${goal.isLocked(now) ? '. Locked until ${Dates.full(goal.lockedUntil!)}' : ''}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            KoloVessel(progress: goal.progress, size: 60),
            const SizedBox(width: KoloSpace.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(goal.name, style: KoloType.headline)),
                      Text('$percent%',
                          style: KoloType.headline.copyWith(fontFeatures: KoloType.tabular)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    children: [
                      AmountText(goal.saved,
                          style: KoloType.subheadline.copyWith(fontWeight: FontWeight.w600)),
                      Text(' of ', style: KoloType.subheadline.copyWith(color: secondary)),
                      AmountText(goal.target, style: KoloType.subheadline.copyWith(color: secondary)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  status,
                  if (goal.isLocked(now)) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(CupertinoIcons.lock_fill, size: 13, color: secondary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text('Locked until ${Dates.full(goal.lockedUntil!)}',
                              style: KoloType.footnote.copyWith(color: secondary)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "On track for June 2027" or "Needs ₦126,250 a month", with an icon.
class GoalStatusLine extends ConsumerWidget {
  const GoalStatusLine({super.key, required this.goal, required this.now});
  final SavingsGoal goal;
  final DateTime now;

  String get text {
    if (goal.isComplete) return 'Goal reached';
    if (goal.isOnTrack(now)) return 'On track for ${Dates.monthYear(goal.targetDate)}';
    return 'Needs ${Money.format(goal.neededPerMonth(now))} a month to finish on time';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final good = goal.isComplete || goal.isOnTrack(now);
    final color = context.resolve(good ? KoloColors.positive : KoloColors.caution);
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
                color: color, fontWeight: FontWeight.w600, fontFeatures: KoloType.tabular),
          ),
        ),
      ],
    );
  }
}
