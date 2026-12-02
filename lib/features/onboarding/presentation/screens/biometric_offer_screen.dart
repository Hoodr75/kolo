import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/auth/presentation/widgets/pin_entry.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';

class BiometricOfferScreen extends ConsumerStatefulWidget {
  const BiometricOfferScreen({super.key});

  @override
  ConsumerState<BiometricOfferScreen> createState() =>
      _BiometricOfferScreenState();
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
          _message =
              '$label couldn’t be set up. You can use your PIN and try '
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
                            kind: kind,
                            size: 72,
                            color: context.resolve(KoloColors.clay),
                          ),
                        ),
                        const SizedBox(height: KoloSpace.xxl),
                        Semantics(
                          header: true,
                          child: Text(
                            'Unlock with ${kind.label}?',
                            style: KoloType.title1,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: KoloSpace.m),
                        Text(
                          'Faster than typing your PIN. You can turn it off any time.',
                          style: KoloType.body.copyWith(color: secondary),
                          textAlign: TextAlign.center,
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: KoloSpace.l),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _message!,
                              textAlign: TextAlign.center,
                              style: KoloType.footnote.copyWith(
                                color: context.resolve(KoloColors.negative),
                              ),
                            ),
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
