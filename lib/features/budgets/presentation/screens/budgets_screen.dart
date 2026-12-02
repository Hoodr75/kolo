import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/budgets/domain/budget_period.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/features/budgets/presentation/screens/category_detail_screen.dart';
import 'package:kolo/features/budgets/presentation/widgets/category_progress_row.dart';
import 'package:kolo/features/budgets/presentation/widgets/charts.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/motion.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/page.dart';
import 'package:kolo/shared/widgets/row_group.dart';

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
          onPrevious: _offset > -_history
              ? () => setState(() => _offset--)
              : null,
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
    void open(CategoryProgress p) => Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) =>
            CategoryDetailScreen(categoryId: p.category.id, period: s.period),
      ),
    );

    final daysText = s.period.contains(s.asOf) && s.daysLeft > 0
        ? '${s.daysLeft} ${s.daysLeft == 1 ? 'day' : 'days'} left'
        : 'Period closed';

    return [
      const SizedBox(height: KoloSpace.s),
      MoneyDisplay(
        s.totalSpent,
        style: KoloType.title1.copyWith(fontSize: 38),
        semanticPrefix: 'Spent ',
      ),
      const SizedBox(height: 4),
      Text(
        'spent of ${amountLabel(ref, s.totalBudget, short: true)}',
        style: KoloType.subheadline.copyWith(
          color: secondary,
          fontFeatures: KoloType.tabular,
        ),
      ),
      const SizedBox(height: KoloSpace.l),
      CategoryStackBar(items: s.categories, height: 14),
      const SizedBox(height: KoloSpace.m),
      Row(
        children: [
          if (left < 0) ...[
            Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              size: 15,
              color: context.resolve(KoloColors.negative),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text.rich(
              TextSpan(
                style: KoloType.subheadline.copyWith(color: secondary),
                children: [
                  TextSpan(
                    text: amountLabel(ref, left.abs(), short: true),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: context.resolve(
                        left < 0 ? KoloColors.negative : KoloColors.label,
                      ),
                      fontFeatures: KoloType.tabular,
                    ),
                  ),
                  TextSpan(
                    text: left >= 0 ? ' left · $daysText' : ' over · $daysText',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SectionHeader('Everyday'),
      RowGroup(
        children: [
          for (final p in s.everyday)
            CategoryProgressRow(progress: p, onTap: () => open(p)),
        ],
      ),
      const SectionHeader('Bills'),
      RowGroup(
        children: [
          for (final p in s.bills)
            CategoryProgressRow(progress: p, onTap: () => open(p)),
        ],
      ),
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
  Widget build(BuildContext context) {
    final secondary = context.resolve(KoloColors.secondaryLabel);
    Widget arrow(IconData icon, String label, VoidCallback? onTap) => Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            icon,
            size: 17,
            color: onTap == null
                ? secondary.withValues(alpha: 0.35)
                : context.resolve(KoloColors.label),
          ),
        ),
      ),
    );

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        decoration: BoxDecoration(
          color: context.resolve(KoloColors.surface),
          borderRadius: BorderRadius.circular(100),
          boxShadow: KoloShadows.raised(context),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            arrow(CupertinoIcons.chevron_left, 'Previous period', onPrevious),
            Flexible(
              child: Semantics(
                liveRegion: true,
                label:
                    '${period.label}, ${isCurrent ? 'this period' : 'past period'}',
                excludeSemantics: true,
                child: Text(
                  period.label,
                  textAlign: TextAlign.center,
                  style: KoloType.subheadline.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            arrow(CupertinoIcons.chevron_right, 'Next period', onNext),
          ],
        ),
      ),
    );
  }
}
