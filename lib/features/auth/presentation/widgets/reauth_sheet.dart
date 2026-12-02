import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/auth/presentation/pin_messages.dart';
import 'package:kolo/features/auth/presentation/widgets/pin_entry.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// Asks the person to prove it's them before a sensitive action, such as
/// breaking a savings lock, turning off biometrics or erasing data
/// (MASVS-AUTH-3).
///
/// Tries biometrics first when enabled, then falls back to the PIN.
/// [allowBiometrics] is false for actions that weaken biometric security.
Future<bool> confirmIdentity(
  BuildContext context,
  WidgetRef ref, {
  required String reason,
  bool allowBiometrics = true,
}) async {
  final auth = ref.read(authProvider);
  if (allowBiometrics && auth.canUseBiometrics) {
    final outcome = await ref
        .read(authProvider.notifier)
        .confirmWithBiometrics();
    if (outcome == BiometricOutcome.success) return true;
  }
  if (!context.mounted) return false;
  final confirmed = await showCupertinoSheet<bool>(
    context: context,
    scrollableBuilder: (context, controller) =>
        _PinConfirmSheet(reason: reason, controller: controller),
  );
  return confirmed ?? false;
}

class _PinConfirmSheet extends ConsumerStatefulWidget {
  const _PinConfirmSheet({required this.reason, required this.controller});
  final String reason;
  final ScrollController controller;

  @override
  ConsumerState<_PinConfirmSheet> createState() => _PinConfirmSheetState();
}

class _PinConfirmSheetState extends ConsumerState<_PinConfirmSheet> {
  String? _message;

  Future<bool> _submit(String pin) async {
    final outcome = await ref.read(authProvider.notifier).confirmPin(pin);
    if (!mounted) return true;
    switch (outcome) {
      case PinAccepted():
        Navigator.pop(context, true);
        return true;
      case PinRejected():
        setState(() => _message = PinMessages.rejected(outcome));
        if (outcome.lockedUntil != null) {
          // Too many attempts: lock the whole app, not just this action.
          Navigator.pop(context, false);
          ref.read(authProvider.notifier).lock();
        }
        return false;
      case PinLockedOut():
        Navigator.pop(context, false);
        ref.read(authProvider.notifier).lock();
        return false;
      case PinErased():
        Navigator.pop(context, false);
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        middle: const Text('Confirm It’s You'),
      ),
      child: SafeArea(
        child: ListView(
          controller: widget.controller,
          padding: const EdgeInsets.all(KoloSpace.xl),
          children: [
            Text(
              widget.reason,
              textAlign: TextAlign.center,
              style: KoloType.subheadline.copyWith(
                color: context.resolve(KoloColors.secondaryLabel),
              ),
            ),
            const SizedBox(height: KoloSpace.xl),
            Center(
              child: PinEntry(
                message: _message,
                messageIsError: _message != null,
                onCompleted: _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
