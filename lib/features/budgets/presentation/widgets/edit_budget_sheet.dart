import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/budgets/domain/budget_category.dart';
import 'package:kolo/features/budgets/domain/budget_period.dart';
import 'package:kolo/features/budgets/presentation/widgets/category_badge.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/sheet.dart';

/// Sets a category's budget, with a suggestion from recent history.
class EditBudgetSheet extends ConsumerStatefulWidget {
  const EditBudgetSheet({
    super.key,
    required this.category,
    required this.controller,
  });
  final BudgetCategory category;
  final ScrollController controller;

  @override
  ConsumerState<EditBudgetSheet> createState() => _EditBudgetSheetState();
}

class _EditBudgetSheetState extends ConsumerState<EditBudgetSheet> {
  late final _amount = TextEditingController(
    text: Money.groupDigits('${widget.category.budget ~/ 100}'),
  );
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
            .where(
              (t) => t.categoryId == widget.category.id && p.contains(t.date),
            )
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
    await ref
        .read(ledgerProvider.notifier)
        .setBudget(widget.category.id, value);
    if (!mounted) return;
    Haptics.success();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(ledgerProvider).value;
    final suggestion = data == null
        ? null
        : _suggestion(data, ref.watch(currentPeriodProvider));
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
          style: KoloType.subheadline.copyWith(
            color: context.resolve(KoloColors.secondaryLabel),
          ),
        ),
        if (suggestion != null) ...[
          const SizedBox(height: KoloSpace.xl),
          KoloCard(
            onTap: () => setState(
              () => _amount.text = Money.groupDigits('${suggestion ~/ 100}'),
            ),
            semanticLabel: 'Use suggested budget, ${Money.spoken(suggestion)}',
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.sparkles,
                  color: context.resolve(KoloColors.clay),
                ),
                const SizedBox(width: KoloSpace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Use ${Money.format(suggestion)}',
                        style: KoloType.headline,
                      ),
                      Text(
                        'Your average over the last two periods.',
                        style: KoloType.footnote.copyWith(
                          color: context.resolve(KoloColors.secondaryLabel),
                        ),
                      ),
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
