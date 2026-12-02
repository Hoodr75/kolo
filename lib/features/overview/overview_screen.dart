import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/insights.dart';
import '../../state/ledger.dart';
import '../../state/preferences.dart';
import '../../state/providers.dart';
import '../../ui/amount_text.dart';
import '../../ui/charts.dart';
import '../../ui/components.dart';
import '../../ui/page.dart';
import '../../ui/rows.dart';
import '../../ui/sheet.dart';
import '../activity/add_transaction_sheet.dart';
import '../activity/transaction_detail_screen.dart';
import '../budgets/category_detail_screen.dart';
import '../goals/goal_detail_screen.dart';
import '../settings/settings_screen.dart';
import '../shell/home_shell.dart';

class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ledger = ref.watch(ledgerProvider);
    final summary = ref.watch(currentSummaryProvider);
    final now = ref.watch(clockProvider)();

    return LargeTitlePage(
      title: 'Overview',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BarIconButton(
            icon: CupertinoIcons.add,
            label: 'Add transaction',
            onPressed: () => showAddTransaction(context),
          ),
          BarIconButton(
            icon: CupertinoIcons.person_crop_circle,
            label: 'Settings',
            onPressed: () => Navigator.of(context).push(
                CupertinoPageRoute<void>(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      onRefresh: () => ref.refresh(ledgerProvider.future),
      children: switch (ledger) {
        AsyncData(:final value) when summary != null =>
          _content(context, ref, value, summary, now),
        AsyncError() => [
            EmptyState(
              icon: CupertinoIcons.wifi_exclamationmark,
              title: 'Kolo couldn’t load your money',
              message: 'Check your connection, then try again.',
              action: CupertinoButton(
                onPressed: () => ref.invalidate(ledgerProvider),
                child: const Text('Try Again'),
              ),
            ),
          ],
        _ => const [_OverviewSkeleton()],
      },
    );
  }

  List<Widget> _content(BuildContext context, WidgetRef ref, LedgerData data,
      PeriodSummary summary, DateTime now) {
    final tabs = HomeTabs.of(context);
    final attention = summary.needingAttention.take(3).toList();
    final goals = [...data.goals]..sort((a, b) => b.progress.compareTo(a.progress));
    final recent = data.transactions.take(5).toList();

    return [
      _SafeToSpendCard(summary: summary),
      SectionHeader(
        attention.isEmpty ? 'Budgets' : 'Needs attention',
        actionLabel: 'See All',
        onAction: () => tabs.select(HomeTab.budgets),
      ),
      if (attention.isEmpty)
        KoloCard(
          child: Row(
            children: [
              Icon(CupertinoIcons.checkmark_circle_fill,
                  color: context.resolve(KoloColors.positive), size: 28),
              const SizedBox(width: KoloSpace.m),
              const Expanded(
                child: Text('Every budget is on track this period.', style: KoloType.body),
              ),
            ],
          ),
        )
      else
        RowGroup(children: [
          for (final p in attention)
            CategoryProgressRow(
              progress: p,
              onTap: () => Navigator.of(context).push(CupertinoPageRoute<void>(
                builder: (_) => CategoryDetailScreen(categoryId: p.category.id),
              )),
            ),
        ]),
      SectionHeader('Goals', actionLabel: 'See All', onAction: () => tabs.select(HomeTab.goals)),
      RowGroup(separatorInset: 62, children: [
        for (final g in goals.take(3))
          GoalRow(
            goal: g,
            now: now,
            onTap: () => Navigator.of(context).push(CupertinoPageRoute<void>(
              builder: (_) => GoalDetailScreen(goalId: g.id),
            )),
          ),
      ]),
      SectionHeader('Recent activity',
          actionLabel: 'See All', onAction: () => tabs.select(HomeTab.activity)),
      if (recent.isEmpty)
        const EmptyState(
          icon: CupertinoIcons.creditcard,
          title: 'No transactions yet',
          message: 'Add what you spend and earn to see it here.',
        )
      else
        RowGroup(children: [
          for (final t in recent)
            TransactionRow(
              txn: t,
              category: data.category(t.categoryId),
              showDate: !Dates.sameDay(t.date, now),
              onTap: () => Navigator.of(context).push(CupertinoPageRoute<void>(
                builder: (_) => TransactionDetailScreen(txnId: t.id),
              )),
            ),
        ]),
    ];
  }
}

class _SafeToSpendCard extends ConsumerWidget {
  const _SafeToSpendCard({required this.summary});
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

class _OverviewSkeleton extends StatelessWidget {
  const _OverviewSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KoloCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBlock(width: 110),
                  SizedBox(height: 14),
                  SkeletonBlock(height: 40, width: 220),
                  SizedBox(height: 14),
                  SkeletonBlock(width: 180),
                  SizedBox(height: 24),
                  SkeletonBlock(height: 120),
                ],
              ),
            ),
            SizedBox(height: 28),
            SkeletonBlock(width: 140, height: 20),
            SizedBox(height: 12),
            KoloCard(child: SkeletonBlock(height: 120)),
          ],
        ),
      );
}
