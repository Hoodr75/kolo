import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/features/budgets/presentation/widgets/charts.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/motion.dart';
import 'package:kolo/shared/widgets/row_group.dart';
import 'package:kolo/shared/widgets/sheet.dart';

/// The hero: fired-clay card with the one number that matters today.
class SafeToSpendCard extends ConsumerWidget {
  const SafeToSpendCard({super.key, required this.summary});
  final PeriodSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final s = summary;
    final overPlan = s.safeToSpend < 0;
    final change = s.changeVersusPrevious;
    final delta = change ?? (s.everydaySpent - s.idealToDate);
    final up = delta > 0;
    final soft = KoloType.subheadline.copyWith(color: KoloColors.onHeroSoft);

    final String paceText;
    if (delta.abs() < 100000) {
      paceText = 'On pace';
    } else if (hidden) {
      paceText = up ? 'Above last period' : 'Below last period';
    } else {
      final amount = Money.short(delta.abs());
      paceText = change == null
          ? '$amount ${up ? 'over' : 'under'} pace'
          : '$amount ${up ? 'above' : 'below'} last period';
    }

    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(28)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [KoloColors.heroTop, KoloColors.heroBottom],
        ),
        boxShadow: KoloShadows.hero,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(28)),
        child: Stack(
          children: [
            // A soft glow in the corner, like light on glazed clay.
            Positioned(
              right: -60,
              top: -80,
              child: Container(
                width: 220,
                height: 220,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0x26FFC7A8), Color(0x00FFC7A8)],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 10, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Safe to spend', style: soft)),
                      _HeroButton(
                        icon: hidden
                            ? CupertinoIcons.eye_slash
                            : CupertinoIcons.eye,
                        label: hidden ? 'Show amounts' : 'Hide amounts',
                        onTap: () {
                          Haptics.tap();
                          ref
                              .read(preferencesProvider.notifier)
                              .setHideAmounts(!hidden);
                        },
                      ),
                      _HeroButton(
                        icon: CupertinoIcons.info,
                        label: 'How safe to spend is worked out',
                        onTap: () => presentSheet<void>(
                          context,
                          (c) => _BreakdownSheet(summary: s, controller: c),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MoneyDisplay(
                          s.safeToSpend,
                          style: KoloType.hero,
                          color: KoloColors.onHero,
                          semanticPrefix: 'Safe to spend: ',
                        ),
                        const SizedBox(height: 6),
                        if (overPlan)
                          Row(
                            children: [
                              const Icon(
                                CupertinoIcons.exclamationmark_triangle_fill,
                                size: 15,
                                color: Color(0xFFFFB8A0),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Over this period’s plan',
                                  style: soft,
                                ),
                              ),
                            ],
                          )
                        else
                          Text(
                            '${amountLabel(ref, s.perDay, short: true)} a day · '
                            '${s.daysLeft} ${s.daysLeft == 1 ? 'day' : 'days'} left',
                            style: soft,
                          ),
                        const SizedBox(height: 22),
                        PaceChart(summary: s, hidden: hidden, onHero: true),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x1FFFFFFF),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                up
                                    ? CupertinoIcons.arrow_up_right
                                    : CupertinoIcons.arrow_down_right,
                                size: 14,
                                color: KoloColors.onHero,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  paceText,
                                  style: KoloType.footnote.copyWith(
                                    color: KoloColors.onHero,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round translucent button on the hero card, with a 44pt hit area.
class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: PressScale(
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Color(0x1FFFFFFF),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: KoloColors.onHero),
          ),
        ),
      ),
    ),
  );
}

/// The working behind "Safe to spend", laid out like a receipt.
class _BreakdownSheet extends StatelessWidget {
  const _BreakdownSheet({required this.summary, required this.controller});
  final PeriodSummary summary;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    Widget line(String label, int amount, {bool total = false}) => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: KoloSpace.xl,
        vertical: 14,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: total ? KoloType.headline : KoloType.body,
            ),
          ),
          AmountText(
            amount,
            signed: !total,
            style: total
                ? KoloType.headline
                : KoloType.amount.copyWith(fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
    return CupertinoPageScaffold(
      backgroundColor: KoloColors.background,
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        backgroundColor: KoloColors.background,
        border: null,
        middle: Text(s.period.label),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Done',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      child: SafeArea(
        child: ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            context.pageInset,
            KoloSpace.l,
            context.pageInset,
            KoloSpace.xxl,
          ),
          children: [
            RowGroup(
              dividers: true,
              separatorInset: KoloSpace.xl,
              children: [
                line('Expected income', s.expectedIncome),
                line('Savings plan', -s.savingsPlanned),
                line('Bills', -s.billsCommitted),
                line('Spent so far', -s.everydaySpent),
                line('Safe to spend', s.safeToSpend, total: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
