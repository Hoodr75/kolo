import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/app/app.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/core/storage/secure_vault.dart';
import 'package:kolo/features/auth/data/biometric_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // No debug logging in release builds. Error details can carry user data
  // (MASVS-STORAGE-2).
  if (kReleaseMode) debugPrint = (String? message, {int? wrapWidth}) {};

  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: PrefKeys.all,
    ),
  );
  final vault = PlatformSecureVault();
  final BiometricGate biometrics = kIsWeb
      ? NoBiometricGate()
      : PlatformBiometricGate();

  // iOS keeps Keychain items after an app is deleted. On the first launch
  // after a fresh install, clear anything left by an earlier install so an
  // old PIN can't unlock a new setup.
  if (prefs.getBool(PrefKeys.installed) != true) {
    await vault.deleteAll();
    await biometrics.clear();
    await prefs.setBool(PrefKeys.installed, true);
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        secureVaultProvider.overrideWithValue(vault),
        biometricGateProvider.overrideWithValue(biometrics),
      ],
      child: const KoloApp(),
    ),
  );
}
