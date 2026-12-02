import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/onboarding/presentation/screens/create_pin_screen.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/kolo_vessel.dart';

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
