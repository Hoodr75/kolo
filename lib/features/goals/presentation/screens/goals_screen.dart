import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/goals/presentation/widgets/goal_tile.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/goals/presentation/screens/goal_detail_screen.dart';
import 'package:kolo/features/goals/presentation/widgets/new_goal_sheet.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/page.dart';
import 'package:kolo/shared/widgets/sheet.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(ledgerProvider).value;
    final now = ref.watch(clockProvider)();
    final period = ref.watch(currentPeriodProvider);

    void newGoal() =>
        presentSheet<void>(context, (c) => NewGoalSheet(controller: c));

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

    final cols = context.isAccessibilityText ? 1 : 2;
    final rows = <List<SavingsGoal>>[
      for (var i = 0; i < data.goals.length; i += cols)
        data.goals.sublist(i, (i + cols).clamp(0, data.goals.length)),
    ];

    return LargeTitlePage(
      title: 'Goals',
      trailing: BarIconButton(
        icon: CupertinoIcons.add,
        label: 'New goal',
        onPressed: newGoal,
      ),
      onRefresh: () => ref.refresh(ledgerProvider.future),
      children: [
        const SizedBox(height: KoloSpace.s),
        MoneyDisplay(
          total,
          style: KoloType.title1.copyWith(fontSize: 38),
          semanticPrefix: 'Total saved ',
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: amountLabel(ref, thisPeriod, signed: true, short: true),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: context.resolve(
                    thisPeriod >= 0 ? KoloColors.positive : KoloColors.negative,
                  ),
                ),
              ),
              const TextSpan(text: ' this period'),
            ],
          ),
          style: KoloType.subheadline.copyWith(
            color: secondary,
            fontFeatures: KoloType.tabular,
          ),
        ),
        const SizedBox(height: KoloSpace.xxl),
        if (data.goals.isEmpty)
          EmptyState(
            art: 'house',
            title: 'Start a goal',
            action: CupertinoButton.filled(
              onPressed: newGoal,
              child: const Text('New Goal'),
            ),
          )
        else
          for (final row in rows) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, g) in row.indexed) ...[
                    if (i > 0) const SizedBox(width: KoloSpace.m),
                    Expanded(
                      child: GoalTile(
                        goal: g,
                        now: now,
                        showStatus: true,
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (_) => GoalDetailScreen(goalId: g.id),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (row.length < cols) ...[
                    const SizedBox(width: KoloSpace.m),
                    const Expanded(child: SizedBox()),
                  ],
                ],
              ),
            ),
            const SizedBox(height: KoloSpace.m),
          ],
      ],
    );
  }
}
