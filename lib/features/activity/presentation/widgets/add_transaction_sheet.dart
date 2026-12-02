import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/sheet.dart';

Future<void> showAddTransaction(BuildContext context, {String? categoryId}) =>
    presentSheet<void>(
      context,
      (controller) =>
          AddTransactionSheet(controller: controller, categoryId: categoryId),
    );

/// Quick add: the amount is focused immediately, the category is a tap and
/// the date defaults to today. Add stays disabled until the entry is valid.
class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({
    super.key,
    required this.controller,
    this.categoryId,
  });
  final ScrollController controller;
  final String? categoryId;

  @override
  ConsumerState<AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  final _amount = TextEditingController();
  final _title = TextEditingController();
  final _note = TextEditingController();
  TxnKind _kind = TxnKind.expense;
  String? _categoryId;
  late DateTime _date = Dates.dateOnly(ref.read(clockProvider)());
  bool _showDatePicker = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.categoryId;
  }

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  int? get _kobo => Money.parseNaira(_amount.text);

  bool get _valid =>
      (_kobo ?? 0) > 0 && (_kind == TxnKind.income || _categoryId != null);

  bool get _dirty =>
      _amount.text.isNotEmpty ||
      _title.text.isNotEmpty ||
      _note.text.isNotEmpty;

  Future<void> _cancel() async {
    if (!_dirty || await confirmDiscard(context)) {
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _save() async {
    final amount = _kobo;
    if (amount == null || !_valid) return;
    setState(() => _saving = true);
    final now = ref.read(clockProvider)();
    final data = ref.read(ledgerProvider).value;
    final category = data?.category(_categoryId);
    final typed = _title.text.trim();
    final txn = Txn(
      id: 'u-${now.microsecondsSinceEpoch}',
      title: typed.isNotEmpty
          ? typed
          : (_kind == TxnKind.income ? 'Income' : category?.name ?? 'Spending'),
      amount: amount,
      kind: _kind,
      categoryId: _kind == TxnKind.expense ? _categoryId : null,
      date: Dates.sameDay(_date, now)
          ? now
          : DateTime(_date.year, _date.month, _date.day, 12),
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    try {
      await ref.read(ledgerProvider.notifier).addTransaction(txn);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showBanner(context, message: 'Kolo couldn’t save this. Try again.');
      return;
    }
    if (!mounted) return;
    Haptics.success();
    final hidden = ref.read(preferencesProvider).hideAmounts;
    final overlay = Overlay.of(context, rootOverlay: true);
    Navigator.of(context).pop();
    showBannerOn(
      overlay,
      message: hidden
          ? 'Transaction added'
          : 'Added ${Money.signed(txn.signedAmount)} · ${txn.title}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(ledgerProvider).value?.categories ?? const [];
    final now = ref.watch(clockProvider)();

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: SheetScaffold(
        title: _kind == TxnKind.expense ? 'New Expense' : 'New Income',
        actionLabel: 'Add',
        busy: _saving,
        onAction: _valid ? _save : null,
        onCancel: _cancel,
        controller: widget.controller,
        children: [
          CupertinoSlidingSegmentedControl<TxnKind>(
            groupValue: _kind,
            onValueChanged: (v) => setState(() => _kind = v ?? _kind),
            children: const {
              TxnKind.expense: Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('Expense'),
              ),
              TxnKind.income: Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('Income'),
              ),
            },
          ),
          const SizedBox(height: KoloSpace.xl),
          AmountField(
            controller: _amount,
            color: _kind == TxnKind.income ? KoloColors.positive : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: KoloSpace.xl),
          if (_kind == TxnKind.expense) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: KoloSpace.s),
              child: Text(
                'Category',
                style: KoloType.footnote.copyWith(
                  color: context.resolve(KoloColors.secondaryLabel),
                ),
              ),
            ),
            Wrap(
              spacing: KoloSpace.s,
              runSpacing: KoloSpace.s,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    label: c.name,
                    art: c.art,
                    color: c.color,
                    selected: c.id == _categoryId,
                    onTap: () => setState(() => _categoryId = c.id),
                  ),
              ],
            ),
            const SizedBox(height: KoloSpace.l),
          ],
          CupertinoListSection.insetGrouped(
            margin: EdgeInsets.zero,
            backgroundColor: KoloColors.background,
            children: [
              CupertinoTextFormFieldRow(
                controller: _title,
                prefix: const Text('Description'),
                placeholder: _kind == TxnKind.expense
                    ? 'Shoprite, Bolt, MTN…'
                    : 'Salary, refund…',
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                textAlign: TextAlign.end,
                onChanged: (_) => setState(() {}),
              ),
              InfoTile(
                title: 'Date',
                info: Dates.dayHeader(_date, now),
                trailing: Icon(
                  _showDatePicker
                      ? CupertinoIcons.chevron_up
                      : CupertinoIcons.chevron_down,
                  size: 16,
                ),
                onTap: () => setState(() => _showDatePicker = !_showDatePicker),
              ),
              if (_showDatePicker)
                SizedBox(
                  height: 216,
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: _date,
                    maximumDate: Dates.dateOnly(
                      now,
                    ).add(const Duration(hours: 23)),
                    minimumDate: Dates.dateOnly(
                      now,
                    ).subtract(const Duration(days: 365)),
                    onDateTimeChanged: (d) =>
                        setState(() => _date = Dates.dateOnly(d)),
                  ),
                ),
              CupertinoTextFormFieldRow(
                controller: _note,
                prefix: const Text('Note'),
                placeholder: 'Optional',
                textAlign: TextAlign.end,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
