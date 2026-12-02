import 'package:flutter/cupertino.dart';
import 'package:kolo/features/onboarding/presentation/screens/welcome_screen.dart';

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
