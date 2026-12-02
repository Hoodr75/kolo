import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/activity/presentation/screens/transaction_detail_screen.dart';
import 'package:kolo/features/activity/presentation/widgets/add_transaction_sheet.dart';
import 'package:kolo/features/activity/presentation/widgets/transaction_row.dart';
import 'package:kolo/features/budgets/domain/budget_period.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/features/budgets/presentation/widgets/category_badge.dart';
import 'package:kolo/features/budgets/presentation/widgets/charts.dart';
import 'package:kolo/features/budgets/presentation/widgets/edit_budget_sheet.dart';
import 'package:kolo/features/budgets/presentation/widgets/status_label.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/page.dart';
import 'package:kolo/shared/widgets/row_group.dart';
import 'package:kolo/shared/widgets/sheet.dart';

class CategoryDetailScreen extends ConsumerWidget {
  const CategoryDetailScreen({
    super.key,
    required this.categoryId,
    this.period,
  });
  final String categoryId;

  /// Defaults to the current period.
  final BudgetPeriod? period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(ledgerProvider).value;
    final now = ref.watch(clockProvider)();
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final BudgetPeriod period = this.period ?? ref.watch(currentPeriodProvider);
    final category = data?.category(categoryId);
    if (data == null || category == null) {
      return const CupertinoPageScaffold(
        child: Center(child: CupertinoActivityIndicator()),
      );
    }

    final summary = PeriodSummary.of(data, period, now);
    final progress = summary.categories.firstWhere(
      (c) => c.category.id == categoryId,
    );
    final txns = data.transactions
        .where((t) => t.categoryId == categoryId && period.contains(t.date))
        .toList();
    final daily = List<int>.filled(period.lengthInDays, 0);
    for (final t in txns) {
      daily[period.dayIndex(t.date)] += t.amount;
    }
    final todayIndex = period.contains(now)
        ? period.dayIndex(now)
        : period.lengthInDays - 1;
    final daysSoFar = todayIndex + 1;
    final average = progress.spent ~/ daysSoFar;
    var peak = 0;
    for (var i = 1; i < daily.length; i++) {
      if (daily[i] > daily[peak]) peak = i;
    }
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final over = progress.left < 0;

    final chartLabel = hidden
        ? 'Daily spending chart. Amounts hidden.'
        : progress.spent == 0
        ? 'Daily spending chart. Nothing spent on ${category.name} this period.'
        : 'Daily spending on ${category.name}, ${period.label}. '
              'Highest day ${Dates.full(period.start.add(Duration(days: peak)))} '
              'at ${Money.spoken(daily[peak])}. Average ${Money.spoken(average)} a day.';

    return LargeTitlePage(
      title: category.name,
      previousPageTitle: 'Budgets',
      trailing: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => presentSheet<void>(
          context,
          (c) => EditBudgetSheet(category: category, controller: c),
        ),
        child: const Text('Edit Budget'),
      ),
      children: [
        KoloCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CategoryBadge(category, size: 44),
                  const SizedBox(width: KoloSpace.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AmountText(
                          progress.spent,
                          style: KoloType.title1,
                          semanticPrefix: 'Spent ',
                        ),
                        Row(
                          children: [
                            Text(
                              'of ',
                              style: KoloType.subheadline.copyWith(
                                color: secondary,
                              ),
                            ),
                            AmountText(
                              progress.budget,
                              style: KoloType.subheadline.copyWith(
                                color: secondary,
                              ),
                              semanticPrefix: 'of a budget of ',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: KoloSpace.m),
              PaceBar(
                value: progress.ratio,
                color:
                    StatusLabel.colorFor(progress.status) ==
                        KoloColors.secondaryLabel
                    ? category.color
                    : StatusLabel.colorFor(progress.status),
                marker: category.isBill ? null : progress.elapsed,
                height: 10,
              ),
              const SizedBox(height: KoloSpace.s),
              Wrap(
                spacing: KoloSpace.m,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusLabel(progress.status, style: KoloType.subheadline),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AmountText(
                        progress.left.abs(),
                        style: KoloType.subheadline.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        over ? ' over budget' : ' left',
                        style: KoloType.subheadline.copyWith(color: secondary),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SectionHeader('Daily spending'),
        KoloCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                children: [
                  Text(
                    'Average ',
                    style: KoloType.subheadline.copyWith(color: secondary),
                  ),
                  AmountText(
                    average,
                    style: KoloType.subheadline.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    ' a day',
                    style: KoloType.subheadline.copyWith(color: secondary),
                  ),
                ],
              ),
              const SizedBox(height: KoloSpace.m),
              DailyBars(
                values: daily,
                color: category.color,
                todayIndex: todayIndex,
                semanticLabel: chartLabel,
              ),
              const SizedBox(height: 6),
              ExcludeSemantics(
                child: Row(
                  children: [
                    Text(
                      Dates.short(period.start),
                      style: KoloType.caption.copyWith(color: secondary),
                    ),
                    const Spacer(),
                    Text(
                      Dates.short(period.lastDay),
                      style: KoloType.caption.copyWith(color: secondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SectionHeader(
          'Transactions',
          actionLabel: 'Add',
          onAction: () => showAddTransaction(context, categoryId: categoryId),
        ),
        if (txns.isEmpty)
          EmptyState(art: category.art, title: 'Nothing spent yet')
        else
          RowGroup(
            children: [
              for (final t in txns)
                TransactionRow(
                  txn: t,
                  category: category,
                  showDate: true,
                  onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => TransactionDetailScreen(txnId: t.id),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
