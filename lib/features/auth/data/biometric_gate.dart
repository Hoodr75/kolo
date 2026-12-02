import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:local_auth/local_auth.dart';

class BiometricCancelled implements Exception {}

class BiometricUnavailable implements Exception {}

/// Biometric unlock that is bound to cryptography, not to a true/false
/// callback (MASVS-AUTH-2, MASTG-TEST-0267).
///
/// A random secret sits in a Keychain/Keystore item that the OS releases only
/// after a successful biometric match:
/// - iOS: `biometryCurrentSet`, so enrolling a new face or finger invalidates
///   the item.
/// - Android: a hardware-backed key that needs Class 3 (strong) biometrics.
///
/// Hooking the biometric prompt to return "success" therefore yields no
/// secret, and the unlock fails.
abstract interface class BiometricGate {
  Future<BiometricKind> availableKind();
  Future<void> storeSecret(String secret);

  /// Prompts for biometrics. Returns null if the item was invalidated
  /// (biometric enrolment changed). Throws [BiometricCancelled] when the
  /// person cancels, and [BiometricUnavailable] on lockout or hardware errors.
  Future<String?> readSecret();
  Future<void> clear();
}

class PlatformBiometricGate implements BiometricGate {
  static const _key = 'kolo.biometric.secret';
  final _auth = LocalAuthentication();

  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accountName: 'com.portfolio.kolo.biometric',
      accessibility: KeychainAccessibility.passcode,
      accessControlFlags: [AccessControlFlag.biometryCurrentSet],
      synchronizable: false,
    ),
    aOptions: AndroidOptions.biometric(
      enforceBiometrics: true,
      biometricType: AndroidBiometricType.strongBiometricOnly,
      storageNamespace: 'kolo_biometric',
      biometricPromptTitle: 'Unlock Kolo',
      biometricPromptSubtitle: 'Confirm it’s you to see your money',
      biometricPromptNegativeButton: 'Use PIN',
    ),
  );

  @override
  Future<BiometricKind> availableKind() async {
    if (kIsWeb) return BiometricKind.none;
    try {
      if (!await _auth.isDeviceSupported()) return BiometricKind.none;
      final types = await _auth.getAvailableBiometrics();
      if (types.isEmpty) return BiometricKind.none;
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        if (types.contains(BiometricType.face)) return BiometricKind.faceId;
        if (types.contains(BiometricType.fingerprint)) {
          return BiometricKind.touchId;
        }
        return BiometricKind.none;
      }
      // Android: the secret needs Class 3 biometrics; weak-only devices
      // fall back to the PIN.
      final strong =
          types.contains(BiometricType.strong) ||
          types.contains(BiometricType.fingerprint);
      if (!strong) return BiometricKind.none;
      if (types.contains(BiometricType.fingerprint)) {
        return BiometricKind.fingerprint;
      }
      if (types.contains(BiometricType.face)) return BiometricKind.face;
      return BiometricKind.generic;
    } on PlatformException {
      return BiometricKind.none;
    } on LocalAuthException {
      return BiometricKind.none;
    }
  }

  @override
  Future<void> storeSecret(String secret) =>
      _storage.write(key: _key, value: secret);

  @override
  Future<String?> readSecret() async {
    try {
      return await _storage.read(key: _key);
    } on PlatformException catch (e) {
      final text = '${e.code} ${e.message}'.toLowerCase();
      if (text.contains('cancel') || text.contains('-128')) {
        throw BiometricCancelled();
      }
      if (text.contains('not found') || text.contains('-25300')) return null;
      throw BiometricUnavailable();
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      // Nothing to clear.
    }
  }
}

/// No biometrics: the web build, or a test.
class NoBiometricGate implements BiometricGate {
  @override
  Future<BiometricKind> availableKind() async => BiometricKind.none;
  @override
  Future<void> storeSecret(String secret) async {}
  @override
  Future<String?> readSecret() async => throw BiometricUnavailable();
  @override
  Future<void> clear() async {}
}
