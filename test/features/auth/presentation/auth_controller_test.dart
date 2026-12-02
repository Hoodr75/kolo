import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolo/core/storage/secure_vault.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';

import '../../../helpers.dart';

void main() {
  late MemoryVault vault;
  late FakeBiometricGate biometrics;
  late TestClock clock;
  late ProviderContainer container;

  AuthController auth() => container.read(authProvider.notifier);
  AuthState state() => container.read(authProvider);

  Future<void> settle() async {
    container.read(authProvider);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() async {
    vault = MemoryVault();
    biometrics = FakeBiometricGate();
    clock = TestClock(DateTime(2026, 12, 1, 10));
    container = ProviderContainer(
      overrides: await testOverrides(
        vault: vault,
        biometrics: biometrics,
        clock: clock,
      ),
    );
    await settle();
  });

  tearDown(() => container.dispose());

  Future<void> setUpPin([String pin = '480261']) async {
    await auth().createPin(pin);
    auth().completeSetup();
  }

  test('starts in setup and never stores the PIN in plain text', () async {
    expect(state().status, AuthStatus.needsSetup);
    await setUpPin();
    expect(state().status, AuthStatus.unlocked);
    expect(vault.values.values.join(), isNot(contains('480261')));
  });

  test('refuses a weak PIN', () async {
    expect(() => auth().createPin('123456'), throwsArgumentError);
  });

  test('locks and unlocks with the PIN', () async {
    await setUpPin();
    auth().lock();
    expect(state().status, AuthStatus.locked);
    expect(await auth().unlockWithPin('480261'), isA<PinAccepted>());
    expect(state().status, AuthStatus.unlocked);
  });

  test(
    'escalates waits after repeated mistakes and survives a restart',
    () async {
      await setUpPin();
      auth().lock();
      for (var i = 1; i <= 4; i++) {
        final r = await auth().unlockWithPin('000001');
        expect(r, isA<PinRejected>());
        expect((r as PinRejected).lockedUntil, isNull);
      }
      final fifth = await auth().unlockWithPin('000001') as PinRejected;
      expect(fifth.lockedUntil, clock.now.add(const Duration(seconds: 30)));

      // Even the right PIN is refused during the wait.
      expect(await auth().unlockWithPin('480261'), isA<PinLockedOut>());

      // The count is persisted, so restarting the app doesn't reset it.
      container.invalidate(authProvider);
      await settle();
      expect(state().failedAttempts, 5);
      expect(state().isLockedOut(clock.now), isTrue);

      clock.advance(const Duration(seconds: 31));
      expect(await auth().unlockWithPin('480261'), isA<PinAccepted>());
      expect(state().failedAttempts, 0);
    },
  );

  test('erases local data on the tenth wrong PIN', () async {
    await setUpPin();
    auth().lock();
    PinOutcome last = const PinAccepted();
    for (var i = 0; i < 10; i++) {
      clock.advance(const Duration(hours: 2)); // Skip each wait.
      last = await auth().unlockWithPin('000001');
    }
    expect(last, isA<PinErased>());
    expect(state().status, AuthStatus.needsSetup);
    expect(vault.values, isEmpty);
  });

  group('biometrics', () {
    test('enabling stores only a digest of the secret', () async {
      await setUpPin();
      expect(await auth().enableBiometrics(), BiometricOutcome.success);
      expect(state().biometricsEnabled, isTrue);
      expect(vault.values.values, isNot(contains(biometrics.stored)));
    });

    test('unlocks when the hardware releases the secret', () async {
      await setUpPin();
      await auth().enableBiometrics();
      auth().lock();
      expect(await auth().unlockWithBiometrics(), BiometricOutcome.success);
      expect(state().status, AuthStatus.unlocked);
    });

    test('a forged success without the secret does not unlock', () async {
      await setUpPin();
      await auth().enableBiometrics();
      auth().lock();
      biometrics.onRead = () => 'forged-value';
      expect(await auth().unlockWithBiometrics(), BiometricOutcome.failed);
      expect(state().status, AuthStatus.locked);
    });

    test('enrolment change disables biometrics and explains why', () async {
      await setUpPin();
      await auth().enableBiometrics();
      auth().lock();
      biometrics.onRead = () => null;
      expect(await auth().unlockWithBiometrics(), BiometricOutcome.invalidated);
      expect(state().biometricsEnabled, isFalse);
      expect(state().notice, contains('Face ID'));
      expect(state().status, AuthStatus.locked);
    });

    test('cancelling keeps the app locked', () async {
      await setUpPin();
      await auth().enableBiometrics();
      auth().lock();
      biometrics.cancel = true;
      expect(await auth().unlockWithBiometrics(), BiometricOutcome.cancelled);
      expect(state().status, AuthStatus.locked);
    });
  });

  test('changing the PIN requires the current one', () async {
    await setUpPin();
    expect(await auth().changePin('111112', '583920'), isA<PinRejected>());
    expect(await auth().changePin('480261', '583920'), isA<PinAccepted>());
    auth().lock();
    expect(await auth().unlockWithPin('583920'), isA<PinAccepted>());
  });
}
