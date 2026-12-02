import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/activity/presentation/screens/transaction_detail_screen.dart';
import 'package:kolo/features/activity/presentation/widgets/add_transaction_sheet.dart';
import 'package:kolo/features/activity/presentation/widgets/transaction_row.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/features/budgets/presentation/screens/category_detail_screen.dart';
import 'package:kolo/features/budgets/presentation/widgets/category_progress_row.dart';
import 'package:kolo/features/goals/presentation/screens/goal_detail_screen.dart';
import 'package:kolo/features/goals/presentation/widgets/goal_row.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/features/overview/presentation/widgets/safe_to_spend_card.dart';
import 'package:kolo/features/settings/presentation/screens/settings_screen.dart';
import 'package:kolo/features/shell/presentation/home_shell.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/page.dart';
import 'package:kolo/shared/widgets/row_group.dart';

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
      SafeToSpendCard(summary: summary),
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
