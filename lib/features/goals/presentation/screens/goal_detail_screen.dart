import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/auth/presentation/widgets/reauth_sheet.dart';
import 'package:kolo/features/goals/presentation/widgets/goal_status_line.dart';
import 'package:kolo/features/goals/presentation/widgets/move_money_sheet.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/kolo_vessel.dart';
import 'package:kolo/shared/widgets/page.dart';
import 'package:kolo/shared/widgets/row_group.dart';
import 'package:kolo/shared/widgets/sheet.dart';

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goalId});
  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(ledgerProvider).value?.goal(goalId);
    final now = ref.watch(clockProvider)();
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    if (goal == null) {
      return const CupertinoPageScaffold(child: Center(child: CupertinoActivityIndicator()));
    }

    final secondary = context.resolve(KoloColors.secondaryLabel);
    final percent = (goal.progress * 100).round();
    final locked = goal.isLocked(now);
    final finish = goal.projectedFinish(now);

    Future<void> withdraw() async {
      if (locked) {
        final breakIt = await showCupertinoModalPopup<bool>(
          context: context,
          builder: (context) => CupertinoActionSheet(
            title: Text('${goal.name} is locked'),
            message: Text(
              'You chose to lock this goal until ${Dates.full(goal.lockedUntil!)} so '
              'the money stays put. Breaking the lock lets you withdraw now and '
              'can’t be undone.',
            ),
            actions: [
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Break Lock'),
              ),
            ],
            cancelButton: CupertinoActionSheetAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep Locked'),
            ),
          ),
        );
        if (!(breakIt ?? false) || !context.mounted) return;
        final confirmed = await confirmIdentity(context, ref,
            reason: 'Confirm it’s you to break the lock on ${goal.name}.');
        if (!confirmed || !context.mounted) return;
        await ref.read(ledgerProvider.notifier).breakLock(goal.id);
        if (!context.mounted) return;
      }
      await presentSheet<void>(
          context, (c) => MoveMoneySheet(goal: goal, withdraw: true, controller: c));
    }

    return LargeTitlePage(
      title: goal.name,
      previousPageTitle: 'Goals',
      children: [
        KoloCard(
          padding: const EdgeInsets.all(KoloSpace.xl),
          child: Column(
            children: [
              KoloVessel(
                progress: goal.progress,
                size: 112,
                semanticLabel: '$percent percent of ${goal.name} saved',
              ),
              const SizedBox(height: KoloSpace.l),
              ExcludeSemantics(
                child: Text('$percent%',
                    style: KoloType.largeTitle.copyWith(fontFeatures: KoloType.tabular)),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  AmountText(goal.saved,
                      style: KoloType.body.copyWith(fontWeight: FontWeight.w600),
                      semanticPrefix: 'Saved '),
                  Text(' saved of ', style: KoloType.body.copyWith(color: secondary)),
                  AmountText(goal.target,
                      style: KoloType.body.copyWith(color: secondary),
                      semanticPrefix: 'of a target of '),
                ],
              ),
              const SizedBox(height: KoloSpace.m),
              Center(child: IntrinsicWidth(child: GoalStatusLine(goal: goal, now: now))),
            ],
          ),
        ),
        const SizedBox(height: KoloSpace.l),
        PrimaryButton(
          label: 'Add Money',
          icon: CupertinoIcons.arrow_down_circle_fill,
          onPressed: () => presentSheet<void>(
              context, (c) => MoveMoneySheet(goal: goal, withdraw: false, controller: c)),
        ),
        const SizedBox(height: KoloSpace.s),
        SecondaryButton(
          label: 'Withdraw',
          icon: locked ? CupertinoIcons.lock_fill : CupertinoIcons.arrow_up_circle,
          onPressed: goal.saved > 0 ? withdraw : null,
        ),
        const SectionHeader('Plan'),
        RowGroup(separatorInset: KoloSpace.l, children: [
          _Fact(label: 'Target date', value: Text(Dates.full(goal.targetDate))),
          _Fact(label: 'Monthly plan', value: _FactAmount(goal.monthlyPlan)),
          _Fact(label: 'Needed each month', value: _FactAmount(goal.neededPerMonth(now))),
          if (finish != null)
            _Fact(label: 'Finishes at this pace', value: Text(Dates.monthYear(finish))),
          _Fact(
            label: 'Lock',
            value: Text(locked ? 'Until ${Dates.short(goal.lockedUntil!)}' : 'Off'),
          ),
        ]),
        const SectionHeader('History'),
        if (goal.contributions.isEmpty)
          const EmptyState(
            icon: CupertinoIcons.tray,
            title: 'No money in yet',
            message: 'Add money to start filling this kolo.',
          )
        else
          RowGroup(children: [
            for (final c in goal.contributions)
              TapRow(
                semanticLabel: '${c.label}, ${c.amount >= 0 ? 'added' : 'withdrew'} '
                    '${hidden ? 'amount hidden' : Money.spoken(c.amount.abs())}, ${Dates.full(c.date)}',
                child: Row(
                  children: [
                    IconBadge(
                      icon: c.amount >= 0
                          ? CupertinoIcons.arrow_down_circle_fill
                          : CupertinoIcons.arrow_up_circle_fill,
                      color: c.amount >= 0 ? KoloColors.clay : KoloColors.secondaryLabel,
                      size: 40,
                    ),
                    const SizedBox(width: KoloSpace.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.label, style: KoloType.body),
                          Text(Dates.full(c.date),
                              style: KoloType.footnote.copyWith(color: secondary)),
                        ],
                      ),
                    ),
                    AmountText(c.amount, signed: true),
                  ],
                ),
              ),
          ]),
      ],
    );
  }
}

class _FactAmount extends StatelessWidget {
  const _FactAmount(this.kobo);
  final int kobo;

  @override
  Widget build(BuildContext context) =>
      AmountText(kobo, style: KoloType.body, color: KoloColors.secondaryLabel);
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});
  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: KoloSpace.l, vertical: 13),
          child: Row(
            children: [
              Expanded(child: Text(label, style: KoloType.body)),
              DefaultTextStyle.merge(
                style: KoloType.body.copyWith(
                    color: context.resolve(KoloColors.secondaryLabel)),
                child: value,
              ),
            ],
          ),
        ),
      );
}
