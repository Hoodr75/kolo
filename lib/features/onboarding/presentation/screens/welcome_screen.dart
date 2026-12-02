import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/onboarding/presentation/screens/create_pin_screen.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/art.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/kolo_vessel.dart';
import 'package:kolo/shared/widgets/motion.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(authProvider.select((s) => s.biometricKind));
    final secondary = context.resolve(KoloColors.secondaryLabel);

    return CupertinoPageScaffold(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(28, 24, 28, 16),
                    children: staggered([
                      const _Scene(),
                      const SizedBox(height: 28),
                      Semantics(
                        header: true,
                        child: Text(
                          'Budget every naira.\nWatch it grow.',
                          style: KoloType.largeTitle.copyWith(fontSize: 38),
                        ),
                      ),
                      const SizedBox(height: 28),
                      const _Feature(
                        art: 'income',
                        text: 'See what’s safe to spend',
                      ),
                      const _Feature(
                        art: 'house',
                        text: 'Fill a kolo for every goal',
                      ),
                      _Feature(
                        art: 'shield',
                        text: kind.label.isEmpty
                            ? 'Locked with your PIN'
                            : 'Locked with ${kind.label}',
                      ),
                    ]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                  child: Column(
                    children: [
                      PrimaryButton(
                        label: 'Get started',
                        onPressed: () => Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (_) => const CreatePinScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: KoloSpace.m),
                      Text(
                        'Preview · sample data',
                        style: KoloType.footnote.copyWith(color: secondary),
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

/// The kolo with a few things people save for floating around it.
class _Scene extends StatelessWidget {
  const _Scene();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.resolve(KoloColors.clayWash),
            ),
          ),
          const KoloVessel(progress: 0.62, size: 118),
          const Positioned(
            left: 8,
            top: 18,
            child: _Float(art: 'house', size: 58, turn: -0.08),
          ),
          const Positioned(
            right: 4,
            top: 34,
            child: _Float(art: 'income', size: 52, turn: 0.1),
          ),
          const Positioned(
            right: 26,
            bottom: 6,
            child: _Float(art: 'gift', size: 50, turn: -0.06),
          ),
          const Positioned(
            left: 30,
            bottom: 14,
            child: _Float(art: 'plane', size: 46, turn: 0.05),
          ),
        ],
      ),
    ),
  );
}

class _Float extends StatelessWidget {
  const _Float({required this.art, required this.size, required this.turn});
  final String art;
  final double size;
  final double turn;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: turn,
    child: Art(art, size: size),
  );
}

class _Feature extends StatelessWidget {
  const _Feature({required this.art, required this.text});
  final String art;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Art(art, size: 40),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: KoloType.callout.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
