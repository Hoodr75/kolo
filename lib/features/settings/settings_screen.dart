import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../security/auth_controller.dart';
import '../../state/ledger.dart';
import '../../state/preferences.dart';
import '../../ui/components.dart';
import '../../ui/pin_entry.dart';
import '../../ui/sheet.dart';
import '../lock/pin_messages.dart';
import '../lock/reauth.dart';
import '../onboarding/onboarding_flow.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final prefs = ref.watch(preferencesProvider);
    final profile = ref.watch(ledgerProvider).value?.profile;
    final kind = auth.biometricKind;

    Future<void> toggleBiometrics(bool on) async {
      final controller = ref.read(authProvider.notifier);
      if (on) {
        final outcome = await controller.enableBiometrics();
        if (outcome == BiometricOutcome.success) Haptics.success();
        return;
      }
      // Turning biometrics off weakens nothing, but it changes how the app is
      // protected, so confirm with the PIN (not with the biometric itself).
      final ok = await confirmIdentity(context, ref,
          reason: 'Enter your PIN to turn off ${kind.label}.', allowBiometrics: false);
      if (ok) await controller.disableBiometrics();
    }

    Future<void> eraseAll() async {
      final ok = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (context) => CupertinoActionSheet(
          title: const Text('Erase all Kolo data on this device?'),
          message: const Text(
              'Your PIN, budgets, goals and transactions will be removed. This can’t be undone.'),
          actions: [
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Erase All Data'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
        ),
      );
      if (!(ok ?? false) || !context.mounted) return;
      final confirmed = await confirmIdentity(context, ref,
          reason: 'Confirm it’s you to erase Kolo’s data from this device.');
      if (confirmed) await ref.read(authProvider.notifier).eraseEverything();
    }

    return CupertinoPageScaffold(
      backgroundColor: KoloColors.background,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Settings'),
        previousPageTitle: 'Overview',
      ),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pageInset - KoloSpace.l),
          children: [
            if (profile != null)
              CupertinoListSection.insetGrouped(
                backgroundColor: KoloColors.background,
                children: [
                  CupertinoListTile(
                    leadingSize: 52,
                    leading: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: context.resolve(KoloColors.clayWash),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(profile.initials,
                          style: KoloType.headline
                              .copyWith(color: context.resolve(KoloColors.clay))),
                    ),
                    title: Text(profile.fullName, style: KoloType.title3),
                    subtitle: const Text('Sample profile'),
                  ),
                ],
              ),
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              header: const Text('Security'),
              footer: Text(
                'Kolo also locks after ${Preferences.idleTimeout.inMinutes} minutes without '
                'activity and hides your screen in the app switcher.',
              ),
              children: [
                if (auth.biometricsAvailable)
                  CupertinoListTile(
                    leading: _SettingIcon(
                      child: BiometricGlyph(
                          kind: kind, size: 20, color: context.resolve(KoloColors.onClay)),
                    ),
                    title: Text('Unlock with ${kind.label}'),
                    trailing: CupertinoSwitch(
                      value: auth.biometricsEnabled,
                      activeTrackColor: KoloColors.clay,
                      onChanged: toggleBiometrics,
                    ),
                  ),
                CupertinoListTile(
                  leading: const _SettingIcon(icon: CupertinoIcons.lock_fill),
                  title: const Text('Change PIN'),
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute<void>(builder: (_) => const ChangePinScreen())),
                ),
                InfoTile(
                  leading: const _SettingIcon(icon: CupertinoIcons.timer),
                  title: 'Auto-Lock',
                  info: prefs.autoLock.shortLabel,
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute<void>(builder: (_) => const _AutoLockScreen())),
                ),
                CupertinoListTile(
                  leading: const _SettingIcon(icon: CupertinoIcons.lock_shield_fill),
                  title: const Text('Lock Now'),
                  onTap: () => ref.read(authProvider.notifier).lock(),
                ),
              ],
            ),
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              header: const Text('Privacy'),
              footer: const Text(
                  'Shows dots instead of amounts everywhere, including to VoiceOver.'),
              children: [
                CupertinoListTile(
                  leading: const _SettingIcon(icon: CupertinoIcons.eye_slash_fill),
                  title: const Text('Hide Amounts'),
                  trailing: CupertinoSwitch(
                    value: prefs.hideAmounts,
                    activeTrackColor: KoloColors.clay,
                    onChanged: (v) => ref.read(preferencesProvider.notifier).setHideAmounts(v),
                  ),
                ),
              ],
            ),
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              header: const Text('Budget'),
              children: [
                InfoTile(
                  leading: const _SettingIcon(icon: CupertinoIcons.briefcase_fill),
                  title: 'Expected Income',
                  info: profile == null || prefs.hideAmounts
                      ? Money.masked
                      : Money.format(profile.expectedIncome),
                  trailing: const CupertinoListTileChevron(),
                  onTap: profile == null
                      ? null
                      : () => presentSheet<void>(
                            context,
                            (c) => _IncomeSheet(initial: profile.expectedIncome, controller: c),
                          ),
                ),
                InfoTile(
                  leading: const _SettingIcon(icon: CupertinoIcons.calendar),
                  title: 'Period Starts',
                  info: 'On the ${Dates.ordinal(prefs.periodStartDay)}',
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute<void>(builder: (_) => const _PeriodStartScreen())),
                ),
              ],
            ),
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              footer: const Text(
                  'Kolo 0.1.0 · Preview with sample data. Your data stays on this device.'),
              children: [
                CupertinoListTile(
                  title: Text('Erase All Data',
                      style: TextStyle(color: context.resolve(KoloColors.negative))),
                  onTap: eraseAll,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingIcon extends StatelessWidget {
  const _SettingIcon({this.icon, this.child});
  final IconData? icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: context.resolve(KoloColors.clay),
          borderRadius: BorderRadius.circular(7),
        ),
        alignment: Alignment.center,
        child: IconTheme(
          data: IconThemeData(color: context.resolve(KoloColors.onClay), size: 18),
          child: child ?? Icon(icon),
        ),
      );
}

class _AutoLockScreen extends ConsumerWidget {
  const _AutoLockScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(preferencesProvider.select((p) => p.autoLock));
    return CupertinoPageScaffold(
      backgroundColor: KoloColors.background,
      navigationBar: const CupertinoNavigationBar(
          middle: Text('Auto-Lock'), previousPageTitle: 'Settings'),
      child: SafeArea(
        child: ListView(
          children: [
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              footer: const Text(
                  'How long Kolo can stay in the background before it asks for your PIN again.'),
              children: [
                for (final option in AutoLock.values)
                  CupertinoListTile(
                    title: Text(option.label),
                    trailing: option == current
                        ? Icon(CupertinoIcons.checkmark_alt, color: context.resolve(KoloColors.clay))
                        : null,
                    onTap: () => ref.read(preferencesProvider.notifier).setAutoLock(option),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodStartScreen extends ConsumerWidget {
  const _PeriodStartScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(preferencesProvider.select((p) => p.periodStartDay));
    return CupertinoPageScaffold(
      backgroundColor: KoloColors.background,
      navigationBar: const CupertinoNavigationBar(
          middle: Text('Period Starts'), previousPageTitle: 'Settings'),
      child: SafeArea(
        child: ListView(
          children: [
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              header: const Text('Day of the month'),
              footer: const Text(
                  'Start your budget on payday so each period matches your salary.'),
              children: [
                for (final day in const [1, 15, 20, 25, 28])
                  CupertinoListTile(
                    title: Text(day == 25 ? 'The 25th (common payday)' : 'The ${Dates.ordinal(day)}'),
                    trailing: day == current
                        ? Icon(CupertinoIcons.checkmark_alt, color: context.resolve(KoloColors.clay))
                        : null,
                    onTap: () => ref.read(preferencesProvider.notifier).setPeriodStartDay(day),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IncomeSheet extends ConsumerStatefulWidget {
  const _IncomeSheet({required this.initial, required this.controller});
  final int initial;
  final ScrollController controller;

  @override
  ConsumerState<_IncomeSheet> createState() => _IncomeSheetState();
}

class _IncomeSheetState extends ConsumerState<_IncomeSheet> {
  late final _amount =
      TextEditingController(text: Money.groupDigits('${widget.initial ~/ 100}'));

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = Money.parseNaira(_amount.text);
    return SheetScaffold(
      title: 'Expected Income',
      actionLabel: 'Save',
      controller: widget.controller,
      onAction: (value ?? 0) > 0
          ? () async {
              await ref.read(ledgerProvider.notifier).setExpectedIncome(value!);
              if (context.mounted) Navigator.of(context).pop();
            }
          : null,
      children: [
        AmountField(controller: _amount, onChanged: (_) => setState(() {})),
        Text(
          'Take-home pay each budget period. Kolo uses it to work out what’s safe to spend.',
          textAlign: TextAlign.center,
          style: KoloType.subheadline.copyWith(color: context.resolve(KoloColors.secondaryLabel)),
        ),
      ],
    );
  }
}

/// Current PIN → new PIN → confirm.
class ChangePinScreen extends ConsumerStatefulWidget {
  const ChangePinScreen({super.key});

  @override
  ConsumerState<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends ConsumerState<ChangePinScreen> {
  String? _current;
  String? _message;

  Future<bool> _checkCurrent(String pin) async {
    final outcome = await ref.read(authProvider.notifier).confirmPin(pin);
    if (!mounted) return true;
    switch (outcome) {
      case PinAccepted():
        setState(() {
          _current = pin;
          _message = null;
        });
        return true;
      case PinRejected():
        setState(() => _message = PinMessages.rejected(outcome));
        if (outcome.lockedUntil != null) ref.read(authProvider.notifier).lock();
        return false;
      case PinLockedOut():
        ref.read(authProvider.notifier).lock();
        return false;
      case PinErased():
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_current != null) {
      return CreatePinScreen(
        title: 'Choose a new PIN',
        onFinished: (pin) async {
          await ref.read(authProvider.notifier).changePin(_current!, pin);
          if (!context.mounted) return;
          Haptics.success();
          final overlay = Overlay.of(context, rootOverlay: true);
          Navigator.of(context).pop();
          showBannerOn(overlay, message: 'PIN changed');
        },
      );
    }
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
          middle: Text('Change PIN'), previousPageTitle: 'Settings'),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(KoloSpace.xl),
            child: Column(
              children: [
                const Text('Enter your current PIN',
                    style: KoloType.title3, textAlign: TextAlign.center),
                const SizedBox(height: KoloSpace.xxl),
                PinEntry(
                  message: _message,
                  messageIsError: _message != null,
                  onCompleted: _checkCurrent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
