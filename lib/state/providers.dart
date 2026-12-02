import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/demo_seed.dart';
import '../data/ledger_repository.dart';
import '../security/vaults.dart';

typedef Clock = DateTime Function();

/// Injected so tests and demos can fix "now".
final clockProvider = Provider<Clock>((ref) => DateTime.now);

/// Overridden in main() and in tests.
final secureVaultProvider =
    Provider<SecureVault>((ref) => throw UnimplementedError('secureVault'));

final biometricGateProvider =
    Provider<BiometricGate>((ref) => throw UnimplementedError('biometricGate'));

final sharedPreferencesProvider = Provider<SharedPreferencesWithCache>(
    (ref) => throw UnimplementedError('sharedPreferences'));

/// Replace with the Cloud Run-backed implementation when the API exists.
final ledgerRepositoryProvider = Provider<LedgerRepository>((ref) {
  final clock = ref.read(clockProvider);
  final prefs = ref.read(sharedPreferencesProvider);
  return DemoLedgerRepository(() => DemoSeed.build(
        now: clock(),
        startDay: prefs.getInt(PrefKeys.periodStartDay) ?? 25,
      ));
});

abstract final class PrefKeys {
  static const installed = 'kolo.installed';
  static const hideAmounts = 'kolo.hideAmounts';
  static const autoLock = 'kolo.autoLock';
  static const periodStartDay = 'kolo.periodStartDay';

  static const all = {installed, hideAmounts, autoLock, periodStartDay};
}
