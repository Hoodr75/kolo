import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/account/presentation/widgets/account_section.dart';
import 'package:kolo/features/ledger/data/ledger_repository.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/auth/presentation/widgets/pin_entry.dart';
import 'package:kolo/features/auth/presentation/widgets/reauth_sheet.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/features/settings/domain/preferences.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/features/settings/presentation/screens/auto_lock_screen.dart';
import 'package:kolo/features/settings/presentation/screens/change_pin_screen.dart';
import 'package:kolo/features/settings/presentation/screens/period_start_screen.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/sheet.dart';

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
      final ok = await confirmIdentity(
        context,
        ref,
        reason: 'Enter your PIN to turn off ${kind.label}.',
        allowBiometrics: false,
      );
      if (ok) await controller.disableBiometrics();
    }

    Future<void> eraseAll() async {
      final ok = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (context) => CupertinoActionSheet(
          title: const Text('Erase all Kolo data on this device?'),
          message: const Text(
            'Your PIN, budgets, goals and transactions will be removed. This can’t be undone.',
          ),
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
      final confirmed = await confirmIdentity(
        context,
        ref,
        reason: 'Confirm it’s you to erase Kolo’s data from this device.',
      );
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
          padding: EdgeInsets.symmetric(
            horizontal: context.pageInset - KoloSpace.l,
          ),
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
                      child: Text(
                        profile.initials,
                        style: KoloType.headline.copyWith(
                          color: context.resolve(KoloColors.clay),
                        ),
                      ),
                    ),
                    title: Text(profile.fullName, style: KoloType.title3),
                    subtitle: const Text('Sample data'),
                  ),
                ],
              ),
            const AccountSection(),
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              header: const Text('Security'),
              footer: Text(
                'Also locks after ${Preferences.idleTimeout.inMinutes} idle minutes.',
              ),
              children: [
                if (auth.biometricsAvailable)
                  CupertinoListTile(
                    leading: _SettingIcon(
                      child: BiometricGlyph(
                        kind: kind,
                        size: 20,
                        color: context.resolve(KoloColors.onClay),
                      ),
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
                    CupertinoPageRoute<void>(
                      builder: (_) => const ChangePinScreen(),
                    ),
                  ),
                ),
                InfoTile(
                  leading: const _SettingIcon(icon: CupertinoIcons.timer),
                  title: 'Auto-Lock',
                  info: prefs.autoLock.shortLabel,
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => const AutoLockScreen(),
                    ),
                  ),
                ),
                CupertinoListTile(
                  leading: const _SettingIcon(
                    icon: CupertinoIcons.lock_shield_fill,
                  ),
                  title: const Text('Lock Now'),
                  onTap: () => ref.read(authProvider.notifier).lock(),
                ),
              ],
            ),
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              header: const Text('Privacy'),

              children: [
                CupertinoListTile(
                  leading: const _SettingIcon(
                    icon: CupertinoIcons.eye_slash_fill,
                  ),
                  title: const Text('Hide Amounts'),
                  trailing: CupertinoSwitch(
                    value: prefs.hideAmounts,
                    activeTrackColor: KoloColors.clay,
                    onChanged: (v) => ref
                        .read(preferencesProvider.notifier)
                        .setHideAmounts(v),
                  ),
                ),
              ],
            ),
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              header: const Text('Budget'),
              children: [
                InfoTile(
                  leading: const _SettingIcon(
                    icon: CupertinoIcons.briefcase_fill,
                  ),
                  title: 'Expected Income',
                  info: profile == null || prefs.hideAmounts
                      ? Money.masked
                      : Money.format(profile.expectedIncome),
                  trailing: const CupertinoListTileChevron(),
                  onTap: profile == null
                      ? null
                      : () => presentSheet<void>(
                          context,
                          (c) => _IncomeSheet(
                            initial: profile.expectedIncome,
                            controller: c,
                          ),
                        ),
                ),
                InfoTile(
                  leading: const _SettingIcon(icon: CupertinoIcons.calendar),
                  title: 'Period Starts',
                  info: 'On the ${Dates.ordinal(prefs.periodStartDay)}',
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => const PeriodStartScreen(),
                    ),
                  ),
                ),
              ],
            ),
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              header: const Text('Data'),
              footer: const Text('Kolo 0.1.0'),
              children: [
                InfoTile(
                  leading: const _SettingIcon(icon: CupertinoIcons.cloud_fill),
                  title: 'Cloud sync',
                  info: switch (ref.watch(syncStatusProvider)) {
                    SyncStatus.cloud => 'On',
                    SyncStatus.local => 'Off · sample data',
                  },
                ),
                CupertinoListTile(
                  title: Text(
                    'Erase All Data',
                    style: TextStyle(
                      color: context.resolve(KoloColors.negative),
                    ),
                  ),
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

class _IncomeSheet extends ConsumerStatefulWidget {
  const _IncomeSheet({required this.initial, required this.controller});
  final int initial;
  final ScrollController controller;

  @override
  ConsumerState<_IncomeSheet> createState() => _IncomeSheetState();
}

class _IncomeSheetState extends ConsumerState<_IncomeSheet> {
  late final _amount = TextEditingController(
    text: Money.groupDigits('${widget.initial ~/ 100}'),
  );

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
          style: KoloType.subheadline.copyWith(
            color: context.resolve(KoloColors.secondaryLabel),
          ),
        ),
      ],
    );
  }
}
