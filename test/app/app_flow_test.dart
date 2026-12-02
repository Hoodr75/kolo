import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolo/app/app.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/core/storage/secure_vault.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';

import '../helpers.dart';

void main() {
  Future<void> enterPin(WidgetTester tester, String pin) async {
    for (final digit in pin.split('')) {
      await tester.tap(find.text(digit).last);
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('first run → create PIN → Overview → lock → unlock', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final overrides = await testOverrides(
      vault: MemoryVault(),
      biometrics: FakeBiometricGate(kind: BiometricKind.none),
      clock: TestClock(DateTime(2026, 12, 9, 18)),
    );
    await tester.pumpWidget(ProviderScope(overrides: overrides, child: const KoloApp()));
    await tester.pump();
    await tester.pump();

    expect(find.text('Welcome to Kolo'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // A weak PIN is refused with a reason.
    await enterPin(tester, '123456');
    expect(find.textContaining('Avoid a run of numbers'), findsOneWidget);

    await enterPin(tester, '480261');
    expect(find.text('Confirm your PIN'), findsOneWidget);
    await enterPin(tester, '480261');

    // Ledger loads after unlock.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Safe to spend'), findsOneWidget);
    expect(find.text('Overview'), findsWidgets);

    // Hide amounts masks every figure.
    await tester.tap(find.byIcon(CupertinoIcons.eye));
    await tester.pump();
    expect(find.text(Money.masked), findsWidgets);

    // Lock, try a wrong PIN, then the right one.
    final container = ProviderScope.containerOf(tester.element(find.byType(KoloApp)));
    container.read(authProvider.notifier).lock();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Enter your Kolo PIN'), findsOneWidget);

    await enterPin(tester, '000001');
    expect(find.text('Incorrect PIN. Try again.'), findsOneWidget);

    await enterPin(tester, '480261');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Enter your Kolo PIN'), findsNothing);
    expect(container.read(authProvider).status, AuthStatus.unlocked);

    // Dispose so session timers are cancelled.
    await tester.pumpWidget(const SizedBox());
  });
}
