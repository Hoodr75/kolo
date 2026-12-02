import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/features/budgets/presentation/widgets/charts.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/page.dart';
import 'package:kolo/shared/widgets/row_group.dart';
import 'package:kolo/shared/widgets/sheet.dart';

class SafeToSpendCard extends ConsumerWidget {
  const SafeToSpendCard({super.key, required this.summary});
  final PeriodSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final s = summary;
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final overPlan = s.safeToSpend < 0;
    final change = s.changeVersusPrevious;
    final trendUp = (change ?? (s.everydaySpent - s.idealToDate)) > 0;

    return KoloCard(
      padding: const EdgeInsets.fromLTRB(KoloSpace.l, KoloSpace.s, KoloSpace.s, KoloSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Safe to spend',
                    style: KoloType.subheadline.copyWith(
                        color: secondary, fontWeight: FontWeight.w600)),
              ),
              BarIconButton(
                icon: CupertinoIcons.info_circle,
                label: 'How safe to spend is worked out',
                onPressed: () => presentSheet<void>(
                    context, (c) => _BreakdownSheet(summary: s, controller: c)),
              ),
              BarIconButton(
                icon: hidden ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                label: hidden ? 'Show amounts' : 'Hide amounts',
                onPressed: () {
                  Haptics.tap();
                  ref.read(preferencesProvider.notifier).setHideAmounts(!hidden);
                },
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: KoloSpace.s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AmountText(
                    s.safeToSpend,
                    style: KoloType.hero,
                    color: overPlan ? KoloColors.negative : null,
                    semanticPrefix: 'Safe to spend: ',
                  ),
                ),
                const SizedBox(height: KoloSpace.xs),
                if (overPlan)
                  Row(
                    children: [
                      Icon(CupertinoIcons.exclamationmark_triangle_fill,
                          size: 16, color: context.resolve(KoloColors.negative)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('You’ve spent more than this period’s plan allows.',
                            style: KoloType.subheadline.copyWith(color: secondary)),
                      ),
                    ],
                  )
                else
                  Text.rich(
                    TextSpan(
                      style: KoloType.subheadline.copyWith(color: secondary),
                      children: [
                        const TextSpan(text: 'About '),
                        TextSpan(
                          text: amountLabel(ref, s.perDay),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: context.resolve(KoloColors.label),
                            fontFeatures: KoloType.tabular,
                          ),
                        ),
                        TextSpan(
                            text: ' a day for the next ${s.daysLeft} '
                                '${s.daysLeft == 1 ? 'day' : 'days'}'),
                      ],
                    ),
                  ),
                const SizedBox(height: KoloSpace.l),
                Container(height: 0.5, color: context.resolve(KoloColors.separator)),
                const SizedBox(height: KoloSpace.m),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      trendUp ? CupertinoIcons.arrow_up_right : CupertinoIcons.arrow_down_right,
                      size: 16,
                      color: context.resolve(trendUp ? KoloColors.caution : KoloColors.positive),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        hidden ? 'Everyday spending compared with last period.' : s.paceSentence(),
                        style: KoloType.subheadline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KoloSpace.m),
                PaceChart(summary: s, hidden: hidden),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows the working behind "Safe to spend", so the number can be trusted.
class _BreakdownSheet extends StatelessWidget {
  const _BreakdownSheet({required this.summary, required this.controller});
  final PeriodSummary summary;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    Widget line(String label, int amount, {bool total = false}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: KoloSpace.l, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: total ? KoloType.headline : KoloType.body),
              ),
              AmountText(amount,
                  signed: !total,
                  style: total ? KoloType.headline : KoloType.amount.copyWith(fontWeight: FontWeight.w400)),
            ],
          ),
        );
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        middle: const Text('Safe to Spend'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.pop(context),
          child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
      child: SafeArea(
        child: ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(context.pageInset, KoloSpace.l, context.pageInset, KoloSpace.xxl),
          children: [
            Text(
              'What’s left of your expected income for ${s.period.label}, after '
              'your savings plan, your bills and what you’ve spent so far.',
              style: KoloType.subheadline
                  .copyWith(color: context.resolve(KoloColors.secondaryLabel)),
            ),
            const SizedBox(height: KoloSpace.l),
            RowGroup(separatorInset: KoloSpace.l, children: [
              line('Expected income', s.expectedIncome),
              line('Savings plan', -s.savingsPlanned),
              line('Bills', -s.billsCommitted),
              line('Everyday spending so far', -s.everydaySpent),
              line('Safe to spend', s.safeToSpend, total: true),
            ]),
            const GroupFootnote(
              'Bills count at their budget until they’re paid, or at what you '
              'paid if that was more. Change your income in Settings.',
            ),
          ],
        ),
      ),
    );
  }
}
