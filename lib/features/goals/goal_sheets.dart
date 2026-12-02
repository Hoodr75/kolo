import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/ledger.dart';
import '../../state/preferences.dart';
import '../../state/providers.dart';
import '../../ui/components.dart';
import '../../ui/kolo_vessel.dart';
import '../../ui/page.dart';
import '../../ui/sheet.dart';

/// Records money going into or out of a goal. Kolo tracks savings; it
/// doesn't move money between banks.
class MoveMoneySheet extends ConsumerStatefulWidget {
  const MoveMoneySheet({
    super.key,
    required this.goal,
    required this.withdraw,
    required this.controller,
  });

  final SavingsGoal goal;
  final bool withdraw;
  final ScrollController controller;

  @override
  ConsumerState<MoveMoneySheet> createState() => _MoveMoneySheetState();
}

class _MoveMoneySheetState extends ConsumerState<MoveMoneySheet> {
  final _amount = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int? get _value => Money.parseNaira(_amount.text);

  String? get _error {
    final v = _value;
    if (v == null) return null;
    if (widget.withdraw && v > widget.goal.saved) {
      return 'You can withdraw up to ${Money.format(widget.goal.saved)}.';
    }
    return null;
  }

  bool get _valid => (_value ?? 0) > 0 && _error == null;

  Future<void> _save() async {
    final v = _value;
    if (v == null || !_valid) return;
    setState(() => _saving = true);
    await ref.read(ledgerProvider.notifier).contribute(
          widget.goal.id,
          widget.withdraw ? -v : v,
          widget.withdraw ? 'Withdrawal' : 'Top-up',
        );
    if (!mounted) return;
    Haptics.success();
    final hidden = ref.read(preferencesProvider).hideAmounts;
    final overlay = Overlay.of(context, rootOverlay: true);
    Navigator.of(context).pop();
    showBannerOn(overlay,
        message: hidden
            ? (widget.withdraw ? 'Withdrawal recorded' : 'Money added')
            : widget.withdraw
                ? 'Withdrew ${Money.format(v)} from ${widget.goal.name}'
                : 'Added ${Money.format(v)} to ${widget.goal.name}');
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.goal;
    final value = _value ?? 0;
    final preview = ((g.saved + (widget.withdraw ? -value : value)) / g.target).clamp(0.0, 1.0);
    final secondary = context.resolve(KoloColors.secondaryLabel);

    return SheetScaffold(
      title: widget.withdraw ? 'Withdraw' : 'Add Money',
      actionLabel: widget.withdraw ? 'Withdraw' : 'Add',
      onAction: _valid ? _save : null,
      busy: _saving,
      controller: widget.controller,
      children: [
        Center(child: KoloVessel(progress: preview, size: 72)),
        const SizedBox(height: KoloSpace.s),
        Text(
          widget.withdraw ? 'From ${g.name}' : 'To ${g.name}',
          textAlign: TextAlign.center,
          style: KoloType.headline,
        ),
        const SizedBox(height: KoloSpace.l),
        AmountField(controller: _amount, onChanged: (_) => setState(() {})),
        const SizedBox(height: KoloSpace.s),
        Semantics(
          liveRegion: true,
          child: Text(
            _error ??
                (g.isComplete
                    ? 'This goal is complete.'
                    : '${Money.format(g.remaining)} to go'),
            textAlign: TextAlign.center,
            style: KoloType.subheadline.copyWith(
              color: _error != null ? context.resolve(KoloColors.negative) : secondary,
            ),
          ),
        ),
        if (!widget.withdraw && !g.isComplete) ...[
          const SizedBox(height: KoloSpace.l),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: KoloSpace.s,
            runSpacing: KoloSpace.s,
            children: [
              for (final quick in {g.monthlyPlan, g.neededPerMonth(ref.read(clockProvider)())}
                  .where((q) => q > 0))
                CupertinoButton.tinted(
                  sizeStyle: CupertinoButtonSize.medium,
                  onPressed: () => setState(
                      () => _amount.text = Money.groupDigits('${quick ~/ 100}')),
                  child: Text(Money.format(quick)),
                ),
            ],
          ),
        ],
        const SizedBox(height: KoloSpace.xl),
        GroupFootnote(
          'Kolo records this against your goal so your plan stays accurate. It doesn’t '
          'move money between bank accounts.',
        ),
      ],
    );
  }
}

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
