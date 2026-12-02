import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/auth/presentation/pin_messages.dart';
import 'package:kolo/features/auth/presentation/widgets/pin_entry.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/kolo_vessel.dart';

/// Hosts the lock screen above the app's navigator in its own navigator, so
/// any sheet or dialog left open stays covered and the lock screen can still
/// show its own action sheets.
class LockScreenHost extends StatelessWidget {
  const LockScreenHost({super.key});

  @override
  Widget build(BuildContext context) => HeroControllerScope.none(
    child: Navigator(
      onGenerateRoute: (_) =>
          PageRouteBuilder<void>(pageBuilder: (_, _, _) => const LockScreen()),
    ),
  );
}

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String? _message;
  bool _messageIsError = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _startLockoutTicker();
    // Offer biometrics once when the lock screen appears; never loop.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = ref.read(authProvider);
      if (auth.canUseBiometrics && !auth.isLockedOut(_now())) _useBiometrics();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  DateTime _now() => ref.read(clockProvider)();

  void _startLockoutTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final auth = ref.read(authProvider);
      if (auth.lockedOutUntil != null) setState(() {});
    });
  }

  Future<void> _useBiometrics() async {
    final controller = ref.read(authProvider.notifier);
    final label = ref.read(authProvider).biometricKind.label;
    final outcome = await controller.unlockWithBiometrics();
    if (!mounted) return;
    switch (outcome) {
      case BiometricOutcome.success:
        Haptics.success();
      case BiometricOutcome.cancelled:
      case BiometricOutcome.invalidated:
        break; // The notice from the controller explains invalidation.
      case BiometricOutcome.unavailable:
        setState(() {
          _message = '$label isn’t available right now. Enter your PIN.';
          _messageIsError = false;
        });
      case BiometricOutcome.failed:
        setState(() {
          _message = 'Kolo couldn’t confirm it’s you. Enter your PIN.';
          _messageIsError = true;
        });
    }
  }

  Future<bool> _submitPin(String pin) async {
    final outcome = await ref.read(authProvider.notifier).unlockWithPin(pin);
    if (!mounted) return true;
    switch (outcome) {
      case PinAccepted():
        Haptics.success();
        return true;
      case PinErased():
        return true;
      case PinRejected():
        setState(() {
          _message = PinMessages.rejected(outcome);
          _messageIsError = true;
        });
        return false;
      case PinLockedOut():
        return false;
    }
  }

  Future<void> _forgotPin() async {
    final erase = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Forgot your PIN?'),
        message: const Text(
          'For your security, Kolo can’t show or reset your PIN. You can erase '
          'Kolo’s data on this device and set it up again with a new PIN.',
        ),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Erase and Set Up Again'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (erase ?? false) await ref.read(authProvider.notifier).eraseEverything();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final now = _now();
    final lockedOut = auth.isLockedOut(now);

    final message = lockedOut
        ? PinMessages.lockedOut(auth.lockedOutUntil!, now)
        : _message;

    return CupertinoPageScaffold(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: KoloSpace.xl,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        const SizedBox(height: KoloSpace.xl),
                        Column(
                          children: [
                            const KoloVessel(progress: 0.6, size: 40),
                            const SizedBox(height: KoloSpace.l),
                            Semantics(
                              header: true,
                              child: Text(
                                'Enter PIN',
                                style: KoloType.title2,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            if (auth.notice != null) ...[
                              const SizedBox(height: KoloSpace.m),
                              _Notice(text: auth.notice!),
                            ],
                            const SizedBox(height: KoloSpace.xl),
                            PinEntry(
                              enabled: !lockedOut,
                              message: message,
                              messageIsError: _messageIsError || lockedOut,
                              biometricKind: auth.biometricKind,
                              onBiometric: auth.canUseBiometrics
                                  ? _useBiometrics
                                  : null,
                              onCompleted: _submitPin,
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: KoloSpace.s),
                          child: CupertinoButton(
                            minimumSize: const Size(44, 44),
                            onPressed: _forgotPin,
                            child: Text(
                              'Forgot PIN?',
                              style: KoloType.subheadline.copyWith(
                                color: context.resolve(KoloColors.clay),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(KoloSpace.m),
      decoration: BoxDecoration(
        color: context.resolve(KoloColors.surface),
        borderRadius: KoloSpace.rowRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.info_circle_fill,
            size: 20,
            color: context.resolve(KoloColors.caution),
          ),
          const SizedBox(width: KoloSpace.s),
          Expanded(child: Text(text, style: KoloType.footnote)),
        ],
      ),
    ),
  );
}
