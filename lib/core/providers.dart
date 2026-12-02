import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/storage/secure_vault.dart';
import 'package:kolo/features/auth/data/biometric_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Clock = DateTime Function();

/// Injected so tests and demos can fix "now".
final clockProvider = Provider<Clock>((ref) => DateTime.now);

/// True when Firebase initialised at startup (set in main). Tests and
/// offline runs leave it false and use local sample data.
final firebaseReadyProvider = Provider<bool>((ref) => false);

/// Overridden in main() and in tests.
final secureVaultProvider = Provider<SecureVault>(
  (ref) => throw UnimplementedError('secureVault'),
);

final biometricGateProvider = Provider<BiometricGate>(
  (ref) => throw UnimplementedError('biometricGate'),
);

final sharedPreferencesProvider = Provider<SharedPreferencesWithCache>(
  (ref) => throw UnimplementedError('sharedPreferences'),
);

abstract final class PrefKeys {
  static const installed = 'kolo.installed';
  static const hideAmounts = 'kolo.hideAmounts';
  static const autoLock = 'kolo.autoLock';
  static const periodStartDay = 'kolo.periodStartDay';

  static const all = {installed, hideAmounts, autoLock, periodStartDay};
}
