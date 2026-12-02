import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/kolo_vessel.dart';
import 'package:kolo/shared/widgets/sheet.dart';

class NewGoalSheet extends ConsumerStatefulWidget {
  const NewGoalSheet({super.key, required this.controller});
  final ScrollController controller;

  @override
  ConsumerState<NewGoalSheet> createState() => _NewGoalSheetState();
}

class _NewGoalSheetState extends ConsumerState<NewGoalSheet> {
  static const _icons = <(IconData, String)>[
    (CupertinoIcons.house_fill, 'Home'),
    (CupertinoIcons.shield_lefthalf_fill, 'Safety net'),
    (CupertinoIcons.airplane, 'Travel'),
    (CupertinoIcons.gift_fill, 'Gift'),
    (CupertinoIcons.book_fill, 'Education'),
    (CupertinoIcons.car_fill, 'Car'),
    (CupertinoIcons.device_laptop, 'Gadget'),
    (CupertinoIcons.heart_fill, 'Family'),
  ];

  final _name = TextEditingController();
  final _target = TextEditingController();
  int _iconIndex = 0;
  late DateTime _targetDate;
  bool _lock = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    _targetDate = DateTime(now.year + 1, now.month, 1);
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  int? get _targetKobo => Money.parseNaira(_target.text);
  bool get _valid => _name.text.trim().isNotEmpty && (_targetKobo ?? 0) > 0;
  bool get _dirty => _name.text.isNotEmpty || _target.text.isNotEmpty;

  SavingsGoal _draft(DateTime now) {
    final target = _targetKobo ?? 0;
    final months = SavingsGoal(
      id: '',
      name: '',
      icon: _icons[_iconIndex].$1,
      target: target,
      targetDate: _targetDate,
      monthlyPlan: 0,
      contributions: const [],
    ).monthsLeft(now);
    return SavingsGoal(
      id: 'g-${now.microsecondsSinceEpoch}',
      name: _name.text.trim(),
      icon: _icons[_iconIndex].$1,
      target: target,
      targetDate: _targetDate,
      // Round the suggested monthly plan up to the nearest ₦500.
      monthlyPlan: ((target / months) / 50000).ceil() * 50000,
      contributions: const [],
      lockedUntil: _lock ? _targetDate : null,
    );
  }

  Future<void> _save() async {
    if (!_valid) return;
    setState(() => _saving = true);
    final goal = _draft(ref.read(clockProvider)());
    await ref.read(ledgerProvider.notifier).saveGoal(goal);
    if (!mounted) return;
    Haptics.success();
    final overlay = Overlay.of(context, rootOverlay: true);
    Navigator.of(context).pop();
    showBannerOn(overlay, message: '${goal.name} created');
  }

  Future<void> _cancel() async {
    if (!_dirty || await confirmDiscard(context)) {
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockProvider)();
    final draft = _draft(now);
    final clay = context.resolve(KoloColors.clay);

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: SheetScaffold(
        title: 'New Goal',
        actionLabel: 'Create',
        onAction: _valid ? _save : null,
        onCancel: _cancel,
        busy: _saving,
        controller: widget.controller,
        children: [
          CupertinoListSection.insetGrouped(
            margin: EdgeInsets.zero,
            backgroundColor: KoloColors.background,
            children: [
              CupertinoTextFormFieldRow(
                controller: _name,
                prefix: const Text('Name'),
                placeholder: 'Rent, new phone…',
                textCapitalization: TextCapitalization.sentences,
                textAlign: TextAlign.end,
                onChanged: (_) => setState(() {}),
              ),
              CupertinoTextFormFieldRow(
                controller: _target,
                prefix: const Text('Target (₦)'),
                placeholder: '500,000',
                keyboardType: TextInputType.number,
                inputFormatters: [NairaInputFormatter()],
                textAlign: TextAlign.end,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
          const SizedBox(height: KoloSpace.l),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: KoloSpace.s),
            child: Text('Icon',
                style: KoloType.footnote.copyWith(color: context.resolve(KoloColors.secondaryLabel))),
          ),
          Wrap(
            spacing: KoloSpace.s,
            runSpacing: KoloSpace.s,
            children: [
              for (final (i, (icon, label)) in _icons.indexed)
                Semantics(
                  button: true,
                  selected: i == _iconIndex,
                  label: label,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => setState(() => _iconIndex = i),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: i == _iconIndex
                            ? clay.withValues(alpha: 0.16)
                            : context.resolve(KoloColors.surface),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: i == _iconIndex ? clay : context.resolve(KoloColors.separator),
                          width: i == _iconIndex ? 2 : 1,
                        ),
                      ),
                      child: Icon(icon, color: i == _iconIndex ? clay : context.resolve(KoloColors.secondaryLabel)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: KoloSpace.l),
          CupertinoListSection.insetGrouped(
            margin: EdgeInsets.zero,
            backgroundColor: KoloColors.background,
            footer: Text(
              _lock
                  ? 'Withdrawals need you to confirm it’s you and break the lock first.'
                  : 'Lock a goal to make it harder to dip into before the target date.',
            ),
            children: [
              InfoTile(title: 'Target date', info: Dates.monthYear(_targetDate)),
              SizedBox(
                height: 160,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.monthYear,
                  initialDateTime: _targetDate,
                  minimumDate: DateTime(now.year, now.month + 1, 1),
                  maximumDate: DateTime(now.year + 10, 12, 1),
                  onDateTimeChanged: (d) =>
                      setState(() => _targetDate = DateTime(d.year, d.month, 1)),
                ),
              ),
              CupertinoListTile(
                title: const Text('Lock until target date'),
                trailing: CupertinoSwitch(
                  value: _lock,
                  activeTrackColor: KoloColors.clay,
                  onChanged: (v) => setState(() => _lock = v),
                ),
              ),
            ],
          ),
          if ((_targetKobo ?? 0) > 0) ...[
            const SizedBox(height: KoloSpace.l),
            KoloCard(
              child: Row(
                children: [
                  KoloVessel(progress: 0.08, size: 40),
                  const SizedBox(width: KoloSpace.m),
                  Expanded(
                    child: Text(
                      'Save ${Money.format(draft.monthlyPlan)} a month to reach '
                      '${Money.format(draft.target)} by ${Dates.monthYear(_targetDate)}.',
                      style: KoloType.subheadline,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
