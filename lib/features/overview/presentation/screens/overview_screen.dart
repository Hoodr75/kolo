import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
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
import 'package:kolo/features/goals/presentation/widgets/goal_tile.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/features/overview/presentation/widgets/safe_to_spend_card.dart';
import 'package:kolo/features/settings/presentation/screens/settings_screen.dart';
import 'package:kolo/features/shell/presentation/home_shell.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/motion.dart';
import 'package:kolo/shared/widgets/page.dart';
import 'package:kolo/shared/widgets/row_group.dart';

class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ledger = ref.watch(ledgerProvider);
    final summary = ref.watch(currentSummaryProvider);
    final now = ref.watch(clockProvider)();
    final profile = ledger.value?.profile;

    return LargeTitlePage(
      title: profile == null ? 'Kolo' : 'Hi, ${profile.firstName}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CircleAction(
            label: 'Add transaction',
            onTap: () => showAddTransaction(context),
            child: Icon(
              CupertinoIcons.add,
              size: 18,
              color: context.resolve(KoloColors.label),
            ),
          ),
          const SizedBox(width: 8),
          _CircleAction(
            label: 'Settings',
            filled: true,
            onTap: () => Navigator.of(context).push(
              CupertinoPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            child: Text(
              profile?.initials ?? '',
              style: KoloType.footnote.copyWith(
                fontWeight: FontWeight.w700,
                color: context.resolve(KoloColors.clay),
              ),
            ),
          ),
        ],
      ),
      onRefresh: () => ref.refresh(ledgerProvider.future),
      children: switch (ledger) {
        AsyncData(:final value) when summary != null => _content(
          context,
          value,
          summary,
          now,
        ),
        AsyncError() => [
          EmptyState(
            icon: CupertinoIcons.wifi_exclamationmark,
            title: 'Couldn’t load',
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

  List<Widget> _content(
    BuildContext context,
    LedgerData data,
    PeriodSummary summary,
    DateTime now,
  ) {
    final tabs = HomeTabs.of(context);
    // Categories that need attention first, then the fullest ones.
    final budgets = [
      ...summary.needingAttention,
      ...(summary.everyday.where((c) => !c.status.needsAttention).toList()
        ..sort((a, b) => b.ratio.compareTo(a.ratio))),
    ].take(3).toList();
    final goals = [...data.goals]
      ..sort((a, b) => b.progress.compareTo(a.progress));
    final recent = data.transactions.take(4).toList();

    return [
      const SizedBox(height: 4),
      SafeToSpendCard(summary: summary),
      SectionHeader(
        'Budgets',
        actionLabel: 'See all',
        onAction: () => tabs.select(HomeTab.budgets),
      ),
      RowGroup(
        children: [
          for (final p in budgets)
            CategoryProgressRow(
              progress: p,
              onTap: () => Navigator.of(context).push(
                CupertinoPageRoute<void>(
                  builder: (_) =>
                      CategoryDetailScreen(categoryId: p.category.id),
                ),
              ),
            ),
        ],
      ),
      SectionHeader(
        'Goals',
        actionLabel: 'See all',
        onAction: () => tabs.select(HomeTab.goals),
      ),
      // Bleeds to the screen edge so the next card peeks in.
      _EdgeToEdge(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: EdgeInsets.symmetric(horizontal: context.pageInset),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, g) in goals.indexed) ...[
                if (i > 0) const SizedBox(width: KoloSpace.m),
                Entrance(
                  index: i,
                  child: GoalTile(
                    goal: g,
                    now: now,
                    width: 164,
                    onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (_) => GoalDetailScreen(goalId: g.id),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      SectionHeader(
        'Recent',
        actionLabel: 'See all',
        onAction: () => tabs.select(HomeTab.activity),
      ),
      if (recent.isEmpty)
        const EmptyState(art: 'income', title: 'Nothing yet')
      else
        RowGroup(
          children: [
            for (final t in recent)
              TransactionRow(
                txn: t,
                category: data.category(t.categoryId),
                showDate: !Dates.sameDay(t.date, now),
                onTap: () => Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => TransactionDetailScreen(txnId: t.id),
                  ),
                ),
              ),
          ],
        ),
    ];
  }
}

/// Cancels the page's side padding so a carousel can run edge to edge.
class _EdgeToEdge extends StatelessWidget {
  const _EdgeToEdge({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final inset = context.pageInset;
    return LayoutBuilder(
      builder: (context, c) => OverflowBox(
        alignment: Alignment.center,
        minWidth: c.maxWidth + inset * 2,
        maxWidth: c.maxWidth + inset * 2,
        fit: OverflowBoxFit.deferToChild,
        // Room for the cards' shadows.
        child: Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: child,
        ),
      ),
    );
  }
}

/// A small round button for the navigation bar, with a 44pt hit area.
class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.label,
    required this.onTap,
    required this.child,
    this.filled = false,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool filled;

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
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.resolve(
                filled ? KoloColors.clayWash : KoloColors.surface,
              ),
              boxShadow: filled ? null : KoloShadows.raised(context),
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _OverviewSkeleton extends StatelessWidget {
  const _OverviewSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 4),
        KoloCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBlock(width: 110),
              SizedBox(height: 16),
              SkeletonBlock(height: 44, width: 220),
              SizedBox(height: 24),
              SkeletonBlock(height: 120),
            ],
          ),
        ),
        SizedBox(height: 36),
        SkeletonBlock(width: 120, height: 20),
        SizedBox(height: 12),
        KoloCard(child: SkeletonBlock(height: 140)),
      ],
    ),
  );
}
