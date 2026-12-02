import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/budget_period.dart';
import '../../state/insights.dart';
import '../../state/ledger.dart';
import '../../state/providers.dart';
import '../../ui/amount_text.dart';
import '../../ui/charts.dart';
import '../../ui/components.dart';
import '../../ui/page.dart';
import '../../ui/rows.dart';
import 'category_detail_screen.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  /// 0 is the current period, -1 the one before, and so on.
  int _offset = 0;
  static const _history = 2;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(ledgerProvider).value;
    final now = ref.watch(clockProvider)();
    var period = ref.watch(currentPeriodProvider);
    for (var i = 0; i > _offset; i--) {
      period = period.previous;
    }

    return LargeTitlePage(
      title: 'Budgets',
      onRefresh: () => ref.refresh(ledgerProvider.future),
      children: [
        _PeriodSwitcher(
          period: period,
          isCurrent: _offset == 0,
          onPrevious: _offset > -_history ? () => setState(() => _offset--) : null,
          onNext: _offset < 0 ? () => setState(() => _offset++) : null,
        ),
        const SizedBox(height: KoloSpace.m),
        if (data == null)
          const Center(child: CupertinoActivityIndicator())
        else
          ..._content(context, PeriodSummary.of(data, period, now)),
      ],
    );
  }

  List<Widget> _content(BuildContext context, PeriodSummary s) {
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final left = s.totalBudget - s.totalSpent;
    void open(CategoryProgress p) => Navigator.of(context).push(CupertinoPageRoute<void>(
          builder: (_) => CategoryDetailScreen(categoryId: p.category.id, period: s.period),
        ));

    return [
      KoloCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Spent', style: KoloType.subheadline.copyWith(color: secondary)),
            const SizedBox(height: 2),
            AmountText(s.totalSpent, style: KoloType.title1, semanticPrefix: 'Spent '),
            Text(
              'of ${amountLabel(ref, s.totalBudget)} budgeted',
              style: KoloType.subheadline.copyWith(color: secondary, fontFeatures: KoloType.tabular),
            ),
            const SizedBox(height: KoloSpace.m),
            CategoryStackBar(items: s.categories),
            const SizedBox(height: KoloSpace.m),
            Row(
              children: [
                Icon(
                  left >= 0
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.exclamationmark_triangle_fill,
                  size: 16,
                  color: context.resolve(left >= 0 ? KoloColors.positive : KoloColors.negative),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text.rich(TextSpan(
                    style: KoloType.subheadline.copyWith(color: secondary),
                    children: [
                      TextSpan(
                        text: amountLabel(ref, left.abs()),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: context.resolve(KoloColors.label),
                          fontFeatures: KoloType.tabular,
                        ),
                      ),
                      TextSpan(
                        text: left >= 0
                            ? (s.period.contains(s.asOf) && s.daysLeft > 0
                                ? ' left · ${s.daysLeft} ${s.daysLeft == 1 ? 'day' : 'days'} to go'
                                : ' left over')
                            : ' over budget',
                      ),
                    ],
                  )),
                ),
              ],
            ),
          ],
        ),
      ),
      const SectionHeader('Everyday spending'),
      RowGroup(children: [
        for (final p in s.everyday) CategoryProgressRow(progress: p, onTap: () => open(p)),
      ]),
      const GroupFootnote(
          'The mark on each bar shows where spending would be if spread evenly across the period.'),
      const SectionHeader('Bills'),
      RowGroup(children: [
        for (final p in s.bills) CategoryProgressRow(progress: p, onTap: () => open(p)),
      ]),
      const GroupFootnote('Bills are left out of the spending pace on Overview.'),
    ];
  }
}

class _PeriodSwitcher extends StatelessWidget {
  const _PeriodSwitcher({
    required this.period,
    required this.isCurrent,
    required this.onPrevious,
    required this.onNext,
  });

  final BudgetPeriod period;
  final bool isCurrent;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          BarIconButton(
            icon: CupertinoIcons.chevron_left,
            label: 'Previous period',
            onPressed: onPrevious,
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  Text(period.label, style: KoloType.headline, textAlign: TextAlign.center),
                  Text(isCurrent ? 'This period' : 'Past period',
                      style: KoloType.footnote
                          .copyWith(color: context.resolve(KoloColors.secondaryLabel))),
                ],
              ),
            ),
          ),
          BarIconButton(
            icon: CupertinoIcons.chevron_right,
            label: 'Next period',
            onPressed: onNext,
          ),
        ],
      );
}
