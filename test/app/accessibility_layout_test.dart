import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolo/app/app.dart';
import 'package:kolo/core/storage/secure_vault.dart';
import 'package:kolo/features/auth/data/pin_hasher.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/goals/presentation/screens/goal_detail_screen.dart';

import '../helpers.dart';

/// Every main screen must lay out without overflow on the smallest iPhone
/// width at 200% text, the size Apple asks apps to support.
void main() {
  for (final (label, scale, size) in [
    ('compact width, 200% text', 2.0, const Size(320, 568)),
    ('regular phone, default text', 1.0, const Size(390, 844)),
    ('tablet width, 135% text', 1.35, const Size(1024, 1366)),
  ]) {
    testWidgets('screens lay out cleanly: $label', (tester) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final vault = MemoryVault();
      final overrides = await testOverrides(
        vault: vault,
        biometrics: FakeBiometricGate(kind: BiometricKind.faceId),
        clock: TestClock(DateTime(2026, 12, 9, 18)),
      );
      vault.values['auth.pin'] = await PinHasher.hash('480261');

      await tester.pumpWidget(
        ProviderScope(overrides: overrides, child: const KoloApp()),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Enter PIN'), findsOneWidget, reason: 'lock screen');

      final container = ProviderScope.containerOf(
        tester.element(find.byType(KoloApp)),
      );
      await container.read(authProvider.notifier).unlockWithPin('480261');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 1));

      Finder tabItem(String label) => find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text(label),
      );

      for (final tab in ['Budgets', 'Activity', 'Goals', 'Overview']) {
        await tester.tap(tabItem(tab));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
      }

      // Settings and a goal detail.
      await tester.tap(find.text('AO')); // Avatar opens Settings.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Change PIN'), findsOneWidget);
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(tabItem('Goals'));
      await tester.pump(const Duration(milliseconds: 500));
      final goal = find.text('Emergency fund');
      await tester.scrollUntilVisible(
        goal,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(goal);
      // A new route is built offstage for one frame while heroes are measured.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 900));
      await tester.scrollUntilVisible(
        find.text('Withdraw'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(GoalDetailScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Withdraw'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });
  }
}
