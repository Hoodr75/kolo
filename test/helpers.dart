import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:kolo/core/providers.dart';
import 'package:kolo/core/storage/secure_vault.dart';
import 'package:kolo/features/auth/data/biometric_gate.dart';
import 'package:kolo/features/auth/data/pin_hasher.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// A clock tests can move forward.
class TestClock {
  TestClock(this.now);
  DateTime now;
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

/// Biometric gate whose behaviour each test controls.
class FakeBiometricGate implements BiometricGate {
  FakeBiometricGate({this.kind = BiometricKind.faceId});

  BiometricKind kind;
  String? stored;

  /// What the next read does: return the stored secret (default), cancel,
  /// return null (enrolment changed) or return a forged value.
  String? Function()? onRead;
  bool cancel = false;

  @override
  Future<BiometricKind> availableKind() async => kind;

  @override
  Future<void> storeSecret(String secret) async => stored = secret;

  @override
  Future<String?> readSecret() async {
    if (cancel) throw BiometricCancelled();
    if (onRead != null) return onRead!();
    return stored;
  }

  @override
  Future<void> clear() async => stored = null;
}

Future<SharedPreferencesWithCache> inMemoryPrefs() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  return SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: PrefKeys.all,
    ),
  );
}

Future<List<Override>> testOverrides({
  required MemoryVault vault,
  required BiometricGate biometrics,
  required TestClock clock,
}) async {
  PinHasher.testIterations = 10;
  final prefs = await inMemoryPrefs();
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    secureVaultProvider.overrideWithValue(vault),
    biometricGateProvider.overrideWithValue(biometrics),
    clockProvider.overrideWithValue(clock.call),
  ];
}
