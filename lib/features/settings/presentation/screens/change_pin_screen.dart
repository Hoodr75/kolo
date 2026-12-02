import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/auth/presentation/pin_messages.dart';
import 'package:kolo/features/auth/presentation/widgets/pin_entry.dart';
import 'package:kolo/features/onboarding/presentation/screens/create_pin_screen.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';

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
        middle: Text('Change PIN'),
        previousPageTitle: 'Settings',
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(KoloSpace.xl),
            child: Column(
              children: [
                Text(
                  'Current PIN',
                  style: KoloType.title2,
                  textAlign: TextAlign.center,
                ),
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
