import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/budget_period.dart';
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

class CategoryDetailScreen extends ConsumerWidget {
  const CategoryDetailScreen({super.key, required this.categoryId, this.period});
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
      return const CupertinoPageScaffold(child: Center(child: CupertinoActivityIndicator()));
    }

    final summary = PeriodSummary.of(data, period, now);
    final progress = summary.categories.firstWhere((c) => c.category.id == categoryId);
    final txns = data.transactions
        .where((t) => t.categoryId == categoryId && period.contains(t.date))
        .toList();
    final daily = List<int>.filled(period.lengthInDays, 0);
    for (final t in txns) {
      daily[period.dayIndex(t.date)] += t.amount;
    }
    final todayIndex = period.contains(now) ? period.dayIndex(now) : period.lengthInDays - 1;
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
                        AmountText(progress.spent, style: KoloType.title1, semanticPrefix: 'Spent '),
                        Row(
                          children: [
                            Text('of ', style: KoloType.subheadline.copyWith(color: secondary)),
                            AmountText(progress.budget,
                                style: KoloType.subheadline.copyWith(color: secondary),
                                semanticPrefix: 'of a budget of '),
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
                color: StatusLabel.colorFor(progress.status) == KoloColors.secondaryLabel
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
                      AmountText(progress.left.abs(),
                          style: KoloType.subheadline.copyWith(fontWeight: FontWeight.w600)),
                      Text(over ? ' over budget' : ' left',
                          style: KoloType.subheadline.copyWith(color: secondary)),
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
                  Text('Average ', style: KoloType.subheadline.copyWith(color: secondary)),
                  AmountText(average,
                      style: KoloType.subheadline.copyWith(fontWeight: FontWeight.w600)),
                  Text(' a day', style: KoloType.subheadline.copyWith(color: secondary)),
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
                    Text(Dates.short(period.start), style: KoloType.caption.copyWith(color: secondary)),
                    const Spacer(),
                    Text(Dates.short(period.lastDay), style: KoloType.caption.copyWith(color: secondary)),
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
          EmptyState(
            icon: category.icon,
            title: 'Nothing spent yet',
            message: 'Spending on ${category.name} this period will appear here.',
          )
        else
          RowGroup(children: [
            for (final t in txns)
              TransactionRow(
                txn: t,
                category: category,
                showDate: true,
                onTap: () => Navigator.of(context).push(CupertinoPageRoute<void>(
                  builder: (_) => TransactionDetailScreen(txnId: t.id),
                )),
              ),
          ]),
      ],
    );
  }
}

/// Sets a category's budget, with a suggestion from recent history.
class EditBudgetSheet extends ConsumerStatefulWidget {
  const EditBudgetSheet({super.key, required this.category, required this.controller});
  final BudgetCategory category;
  final ScrollController controller;

  @override
  ConsumerState<EditBudgetSheet> createState() => _EditBudgetSheetState();
}

class _EditBudgetSheetState extends ConsumerState<EditBudgetSheet> {
  late final _amount = TextEditingController(
      text: Money.groupDigits('${widget.category.budget ~/ 100}'));
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// Average spend over the previous two periods, rounded to ₦1,000.
  int? _suggestion(LedgerData data, BudgetPeriod current) {
    final periods = [current.previous, current.previous.previous];
    final totals = [
      for (final p in periods)
        data.transactions
            .where((t) => t.categoryId == widget.category.id && p.contains(t.date))
            .fold(0, (s, t) => s + t.amount),
    ].where((t) => t > 0).toList();
    if (totals.isEmpty) return null;
    final avg = totals.reduce((a, b) => a + b) / totals.length;
    return (avg / 100000).round() * 100000;
  }

  Future<void> _save() async {
    final value = Money.parseNaira(_amount.text);
    if (value == null) return;
    setState(() => _saving = true);
    await ref.read(ledgerProvider.notifier).setBudget(widget.category.id, value);
    if (!mounted) return;
    Haptics.success();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(ledgerProvider).value;
    final suggestion = data == null ? null : _suggestion(data, ref.watch(currentPeriodProvider));
    final valid = (Money.parseNaira(_amount.text) ?? 0) > 0;

    return SheetScaffold(
      title: '${widget.category.name} Budget',
      actionLabel: 'Save',
      onAction: valid ? _save : null,
      busy: _saving,
      controller: widget.controller,
      children: [
        Center(child: CategoryBadge(widget.category, size: 52)),
        const SizedBox(height: KoloSpace.l),
        AmountField(
          controller: _amount,
          label: 'Budget per period in naira',
          onChanged: (_) => setState(() {}),
        ),
        Text(
          'per budget period',
          textAlign: TextAlign.center,
          style: KoloType.subheadline.copyWith(color: context.resolve(KoloColors.secondaryLabel)),
        ),
        if (suggestion != null) ...[
          const SizedBox(height: KoloSpace.xl),
          KoloCard(
            onTap: () => setState(() =>
                _amount.text = Money.groupDigits('${suggestion ~/ 100}')),
            semanticLabel: 'Use suggested budget, ${Money.spoken(suggestion)}',
            child: Row(
              children: [
                Icon(CupertinoIcons.sparkles, color: context.resolve(KoloColors.clay)),
                const SizedBox(width: KoloSpace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Use ${Money.format(suggestion)}', style: KoloType.headline),
                      Text('Your average over the last two periods.',
                          style: KoloType.footnote.copyWith(
                              color: context.resolve(KoloColors.secondaryLabel))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
