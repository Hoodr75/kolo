import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../security/auth_controller.dart';
import '../../security/pin_policy.dart';
import '../../ui/components.dart';
import '../../ui/kolo_vessel.dart';
import '../../ui/pin_entry.dart';

/// First run: welcome → create PIN → confirm PIN → offer biometrics.
/// Short and in a nested navigator, so the main stack starts clean.
class OnboardingFlow extends StatelessWidget {
  const OnboardingFlow({super.key});

  @override
  Widget build(BuildContext context) => Navigator(
        onGenerateRoute: (_) =>
            CupertinoPageRoute<void>(builder: (_) => const WelcomeScreen()),
      );
}

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(authProvider.select((s) => s.biometricKind));
    final lockLine = kind.label.isEmpty
        ? 'Kolo locks with your PIN, and your data stays on this device.'
        : 'Kolo locks with your PIN or ${kind.label}, and your data stays on this device.';
    final secondary = context.resolve(KoloColors.secondaryLabel);

    return CupertinoPageScaffold(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(32, 56, 32, 24),
                    children: [
                      const Center(child: KoloVessel(progress: 0.62, size: 88)),
                      const SizedBox(height: KoloSpace.xxl),
                      Semantics(
                        header: true,
                        child: const Text('Welcome to Kolo',
                            style: KoloType.largeTitle, textAlign: TextAlign.center),
                      ),
                      const SizedBox(height: KoloSpace.s),
                      Text(
                        'Budget every naira and watch your savings fill up.',
                        style: KoloType.body.copyWith(color: secondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 40),
                      const _Feature(
                        icon: CupertinoIcons.chart_pie_fill,
                        title: 'Know what’s safe to spend',
                        body: 'See what’s left after bills and savings, and how '
                            'your spending is pacing this period.',
                      ),
                      const _Feature(
                        icon: CupertinoIcons.house_fill,
                        title: 'Save for what matters',
                        body: 'Fill a kolo for rent, emergencies and the moments '
                            'you’re planning for.',
                      ),
                      _Feature(
                        icon: CupertinoIcons.lock_shield_fill,
                        title: 'Private by design',
                        body: lockLine,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Column(
                    children: [
                      Text(
                        'This preview uses sample data.',
                        style: KoloType.footnote.copyWith(color: secondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: KoloSpace.m),
                      PrimaryButton(
                        label: 'Continue',
                        onPressed: () => Navigator.of(context).push(
                          CupertinoPageRoute<void>(builder: (_) => const CreatePinScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: KoloSpace.xxl),
        child: MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(icon, size: 32, color: context.resolve(KoloColors.clay)),
              ),
              const SizedBox(width: KoloSpace.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: KoloType.headline),
                    const SizedBox(height: 2),
                    Text(body,
                        style: KoloType.subheadline.copyWith(
                            color: context.resolve(KoloColors.secondaryLabel))),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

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

class BiometricOfferScreen extends ConsumerStatefulWidget {
  const BiometricOfferScreen({super.key});

  @override
  ConsumerState<BiometricOfferScreen> createState() => _BiometricOfferScreenState();
}

class _BiometricOfferScreenState extends ConsumerState<BiometricOfferScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _enable() async {
    setState(() => _busy = true);
    final auth = ref.read(authProvider.notifier);
    final outcome = await auth.enableBiometrics();
    if (!mounted) return;
    final label = ref.read(authProvider).biometricKind.label;
    switch (outcome) {
      case BiometricOutcome.success:
        Haptics.success();
        auth.completeSetup();
      case BiometricOutcome.cancelled:
        setState(() => _busy = false);
      case BiometricOutcome.unavailable:
      case BiometricOutcome.invalidated:
      case BiometricOutcome.failed:
        setState(() {
          _busy = false;
          _message = '$label couldn’t be set up. You can use your PIN and try '
              'again later in Settings.';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = ref.watch(authProvider.select((s) => s.biometricKind));
    final secondary = context.resolve(KoloColors.secondaryLabel);
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        border: null,
        backgroundColor: KoloColors.background,
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(top: 48),
                      children: [
                        Center(
                          child: BiometricGlyph(
                              kind: kind, size: 72, color: context.resolve(KoloColors.clay)),
                        ),
                        const SizedBox(height: KoloSpace.xxl),
                        Semantics(
                          header: true,
                          child: Text('Unlock with ${kind.label}?',
                              style: KoloType.title1, textAlign: TextAlign.center),
                        ),
                        const SizedBox(height: KoloSpace.m),
                        Text(
                          'Open Kolo with ${kind.isFace ? 'a glance' : 'a touch'} '
                          'instead of typing your PIN. Your PIN still works, and you '
                          'can turn this off in Settings.',
                          style: KoloType.body.copyWith(color: secondary),
                          textAlign: TextAlign.center,
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: KoloSpace.l),
                          Semantics(
                            liveRegion: true,
                            child: Text(_message!,
                                textAlign: TextAlign.center,
                                style: KoloType.footnote.copyWith(
                                    color: context.resolve(KoloColors.negative))),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PrimaryButton(
                    label: 'Use ${kind.label}',
                    busy: _busy,
                    onPressed: _enable,
                  ),
                  const SizedBox(height: KoloSpace.s),
                  CupertinoButton(
                    minimumSize: const Size(44, 44),
                    onPressed: _busy
                        ? null
                        : () => ref.read(authProvider.notifier).completeSetup(),
                    child: const Text('Not Now'),
                  ),
                  const SizedBox(height: KoloSpace.s),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
