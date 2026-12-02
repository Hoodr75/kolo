import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/auth/domain/pin_policy.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/auth/presentation/widgets/pin_entry.dart';
import 'package:kolo/features/onboarding/presentation/screens/biometric_offer_screen.dart';
import 'package:kolo/shared/design_system/theme.dart';

enum _PinStep { create, confirm }

/// Creates and confirms the PIN. Also used, with [onFinished], to change it.
class CreatePinScreen extends ConsumerStatefulWidget {
  const CreatePinScreen({super.key, this.onFinished, this.title = 'Create a PIN'});

  /// Called with the confirmed PIN instead of continuing onboarding.
  final Future<void> Function(String pin)? onFinished;
  final String title;

  @override
  ConsumerState<CreatePinScreen> createState() => _CreatePinScreenState();
}

class _CreatePinScreenState extends ConsumerState<CreatePinScreen> {
  _PinStep _step = _PinStep.create;
  String? _first;
  String? _message;
  bool _error = false;

  Future<bool> _onCompleted(String pin) async {
    if (_step == _PinStep.create) {
      final issue = PinPolicy.check(pin);
      if (issue != null) {
        setState(() {
          _message = PinPolicy.message(issue);
          _error = true;
        });
        return false;
      }
      setState(() {
        _first = pin;
        _step = _PinStep.confirm;
        _message = null;
        _error = false;
      });
      return true;
    }

    if (pin != _first) {
      setState(() {
        _step = _PinStep.create;
        _first = null;
        _message = 'Those PINs didn’t match. Create your PIN again.';
        _error = true;
      });
      return false;
    }

    if (widget.onFinished != null) {
      await widget.onFinished!(pin);
      return true;
    }

    final auth = ref.read(authProvider.notifier);
    await auth.createPin(pin);
    if (!mounted) return true;
    if (ref.read(authProvider).biometricsAvailable) {
      await Navigator.of(context).push(
          CupertinoPageRoute<void>(builder: (_) => const BiometricOfferScreen()));
    } else {
      auth.completeSetup();
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final creating = _step == _PinStep.create;
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        border: null,
        backgroundColor: KoloColors.background,
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: KoloSpace.xl, vertical: KoloSpace.l),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                children: [
                  Semantics(
                    header: true,
                    child: Text(creating ? widget.title : 'Confirm your PIN',
                        style: KoloType.title2, textAlign: TextAlign.center),
                  ),
                  const SizedBox(height: KoloSpace.s),
                  Text(
                    creating
                        ? 'Choose ${PinPolicy.length} digits you’ll use to unlock Kolo. '
                            'Don’t reuse your bank card or phone PIN.'
                        : 'Enter the same ${PinPolicy.length} digits again.',
                    textAlign: TextAlign.center,
                    style: KoloType.subheadline
                        .copyWith(color: context.resolve(KoloColors.secondaryLabel)),
                  ),
                  const SizedBox(height: KoloSpace.xxl),
                  PinEntry(
                    key: ValueKey(_step),
                    message: _message,
                    messageIsError: _error,
                    onCompleted: _onCompleted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
