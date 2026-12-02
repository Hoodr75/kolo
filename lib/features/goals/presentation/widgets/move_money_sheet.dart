import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/goals/domain/savings_goal.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/kolo_vessel.dart';
import 'package:kolo/shared/widgets/page.dart';
import 'package:kolo/shared/widgets/sheet.dart';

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
    await ref
        .read(ledgerProvider.notifier)
        .contribute(
          widget.goal.id,
          widget.withdraw ? -v : v,
          widget.withdraw ? 'Withdrawal' : 'Top-up',
        );
    if (!mounted) return;
    Haptics.success();
    final hidden = ref.read(preferencesProvider).hideAmounts;
    final overlay = Overlay.of(context, rootOverlay: true);
    Navigator.of(context).pop();
    showBannerOn(
      overlay,
      message: hidden
          ? (widget.withdraw ? 'Withdrawal recorded' : 'Money added')
          : widget.withdraw
          ? 'Withdrew ${Money.format(v)} from ${widget.goal.name}'
          : 'Added ${Money.format(v)} to ${widget.goal.name}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.goal;
    final value = _value ?? 0;
    final preview = ((g.saved + (widget.withdraw ? -value : value)) / g.target)
        .clamp(0.0, 1.0);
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
              color: _error != null
                  ? context.resolve(KoloColors.negative)
                  : secondary,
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
              for (final quick in {
                g.monthlyPlan,
                g.neededPerMonth(ref.read(clockProvider)()),
              }.where((q) => q > 0))
                CupertinoButton.tinted(
                  sizeStyle: CupertinoButtonSize.medium,
                  onPressed: () => setState(
                    () => _amount.text = Money.groupDigits('${quick ~/ 100}'),
                  ),
                  child: Text(Money.format(quick)),
                ),
            ],
          ),
        ],
        const SizedBox(height: KoloSpace.xl),
        const GroupFootnote('Recorded in Kolo. No money moves.'),
      ],
    );
  }
}
