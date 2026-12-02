import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/app/app.dart';
import 'package:kolo/core/firebase/firebase_options.dart';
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

  final firebaseReady = await _startFirebase();

  runApp(
    ProviderScope(
      overrides: [
        firebaseReadyProvider.overrideWithValue(firebaseReady),
        sharedPreferencesProvider.overrideWithValue(prefs),
        secureVaultProvider.overrideWithValue(vault),
        biometricGateProvider.overrideWithValue(biometrics),
      ],
      child: const KoloApp(),
    ),
  );
}

/// reCAPTCHA Enterprise site key for App Check on the web. Public by design;
/// it only works on kolo-portfolio.web.app, firebaseapp.com and localhost.
const _recaptchaSiteKey = '6LfGJj0uAAAAANCMz7Aaeh2nGaOokHUVie0SQI66';

/// Starts Firebase and App Check. Returns false, and the app runs on local
/// sample data, if Firebase can't start, so a config problem never blocks
/// the app.
Future<bool> _startFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    return false;
  }
  // App Check runs separately and on a time limit: a slow or blocked
  // attestation service must never stop the app from opening.
  try {
    await _startAppCheck().timeout(const Duration(seconds: 5));
  } catch (_) {
    // Carry on. If enforcement is on, Firestore calls without a valid token
    // fail and the ledger falls back to local data.
  }
  return true;
}

/// Only genuine copies of the app get App Check tokens. Web uses reCAPTCHA
/// Enterprise (key limited to Kolo's domains); Android uses Play Integrity,
/// iOS App Attest. Debug builds use the debug provider; register the token
/// they print in the Firebase console.
Future<void> _startAppCheck() {
  if (kIsWeb) {
    return FirebaseAppCheck.instance.activate(
      providerWeb: ReCaptchaEnterpriseProvider(_recaptchaSiteKey),
    );
  }
  return FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
    providerApple: kDebugMode
        ? const AppleDebugProvider()
        : const AppleAppAttestWithDeviceCheckFallbackProvider(),
  );
}
