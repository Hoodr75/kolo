import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/ledger.dart';
import '../state/preferences.dart';
import '../state/providers.dart';
import 'pin_hasher.dart';
import 'pin_policy.dart';
import 'vaults.dart';

enum AuthStatus { loading, needsSetup, locked, unlocked }

@immutable
class AuthState {
  const AuthState({
    required this.status,
    this.biometricKind = BiometricKind.none,
    this.biometricsEnabled = false,
    this.failedAttempts = 0,
    this.lockedOutUntil,
    this.notice,
  });

  final AuthStatus status;

  /// What the device offers. [BiometricKind.none] on the web or when nothing
  /// is enrolled.
  final BiometricKind biometricKind;
  final bool biometricsEnabled;
  final int failedAttempts;
  final DateTime? lockedOutUntil;

  /// One-off message for the lock screen, for example after biometric
  /// enrolment changed.
  final String? notice;

  bool get biometricsAvailable => biometricKind != BiometricKind.none;
  bool get canUseBiometrics => biometricsEnabled && biometricsAvailable;

  bool isLockedOut(DateTime now) =>
      lockedOutUntil != null && now.isBefore(lockedOutUntil!);

  AuthState copyWith({
    AuthStatus? status,
    BiometricKind? biometricKind,
    bool? biometricsEnabled,
    int? failedAttempts,
    DateTime? lockedOutUntil,
    bool clearLockout = false,
    String? notice,
    bool clearNotice = false,
  }) =>
      AuthState(
        status: status ?? this.status,
        biometricKind: biometricKind ?? this.biometricKind,
        biometricsEnabled: biometricsEnabled ?? this.biometricsEnabled,
        failedAttempts: failedAttempts ?? this.failedAttempts,
        lockedOutUntil:
            clearLockout ? null : (lockedOutUntil ?? this.lockedOutUntil),
        notice: clearNotice ? null : (notice ?? this.notice),
      );
}

sealed class PinOutcome {
  const PinOutcome();
}

class PinAccepted extends PinOutcome {
  const PinAccepted();
}

class PinRejected extends PinOutcome {
  const PinRejected({required this.failures, this.lockedUntil});
  final int failures;
  final DateTime? lockedUntil;
  int get attemptsBeforeErase => LockoutPolicy.attemptsBeforeErase(failures);
}

class PinLockedOut extends PinOutcome {
  const PinLockedOut(this.until);
  final DateTime until;
}

/// Too many wrong PINs: local data was erased.
class PinErased extends PinOutcome {
  const PinErased();
}

enum BiometricOutcome { success, cancelled, invalidated, unavailable, failed }

/// Owns the app's lock state (MASVS-AUTH-2, MASVS-AUTH-3).
///
/// loading → needsSetup (no PIN yet) → unlocked
/// loading → locked → unlocked → locked (background timeout, idle, Lock Now)
class AuthController extends Notifier<AuthState> {
  static const _kPin = 'auth.pin';
  static const _kFailures = 'auth.failures';
  static const _kLockout = 'auth.lockoutUntil';
  static const _kBiometricVerifier = 'auth.biometricVerifier';

  SecureVault get _vault => ref.read(secureVaultProvider);
  BiometricGate get _biometrics => ref.read(biometricGateProvider);
  DateTime _now() => ref.read(clockProvider)();

  @override
  AuthState build() {
    scheduleMicrotask(_restore);
    return const AuthState(status: AuthStatus.loading);
  }

  Future<void> _restore() async {
    final pin = await _vault.read(_kPin);
    final failures = int.tryParse(await _vault.read(_kFailures) ?? '') ?? 0;
    final lockoutMs = int.tryParse(await _vault.read(_kLockout) ?? '');
    final kind = await _biometrics.availableKind();
    final verifier = await _vault.read(_kBiometricVerifier);
    if (!ref.mounted) return;
    state = AuthState(
      status: pin == null ? AuthStatus.needsSetup : AuthStatus.locked,
      biometricKind: kind,
      biometricsEnabled: verifier != null && kind != BiometricKind.none,
      failedAttempts: failures,
      lockedOutUntil: lockoutMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lockoutMs),
    );
  }

  // Setup -------------------------------------------------------------------

  /// Stores a new PIN. Throws [ArgumentError] if it breaks [PinPolicy].
  Future<void> createPin(String pin) async {
    final issue = PinPolicy.check(pin);
    if (issue != null) throw ArgumentError(PinPolicy.message(issue));
    await _vault.write(_kPin, await PinHasher.hash(pin));
    await _clearFailures();
  }

  void completeSetup() {
    state = state.copyWith(
        status: AuthStatus.unlocked, failedAttempts: 0, clearLockout: true);
  }

  // Unlock ------------------------------------------------------------------

  Future<PinOutcome> unlockWithPin(String pin) => _checkPin(pin, unlock: true);

  /// Re-authentication before a sensitive action. Doesn't change lock state,
  /// but wrong attempts still count toward the lockout.
  Future<PinOutcome> confirmPin(String pin) => _checkPin(pin, unlock: false);

  Future<PinOutcome> _checkPin(String pin, {required bool unlock}) async {
    final now = _now();
    if (state.isLockedOut(now)) return PinLockedOut(state.lockedOutUntil!);

    final record = await _vault.read(_kPin);
    if (record == null) {
      state = state.copyWith(status: AuthStatus.needsSetup);
      return const PinErased();
    }
    if (await PinHasher.verify(pin, record)) {
      await _clearFailures();
      state = state.copyWith(
        status: unlock ? AuthStatus.unlocked : null,
        failedAttempts: 0,
        clearLockout: true,
        clearNotice: true,
      );
      return const PinAccepted();
    }
    return _registerFailure(now);
  }

  Future<PinOutcome> _registerFailure(DateTime now) async {
    final failures = state.failedAttempts + 1;
    if (failures >= LockoutPolicy.maxAttempts) {
      await eraseEverything();
      return const PinErased();
    }
    final wait = LockoutPolicy.waitAfter(failures);
    final until = wait == null ? null : now.add(wait);
    await _vault.write(_kFailures, '$failures');
    if (until != null) {
      await _vault.write(_kLockout, '${until.millisecondsSinceEpoch}');
    }
    state = state.copyWith(failedAttempts: failures, lockedOutUntil: until);
    return PinRejected(failures: failures, lockedUntil: until);
  }

  Future<void> _clearFailures() async {
    await _vault.delete(_kFailures);
    await _vault.delete(_kLockout);
  }

  Future<BiometricOutcome> unlockWithBiometrics() =>
      _checkBiometrics(unlock: true);

  Future<BiometricOutcome> confirmWithBiometrics() =>
      _checkBiometrics(unlock: false);

  Future<BiometricOutcome> _checkBiometrics({required bool unlock}) async {
    if (!state.canUseBiometrics) return BiometricOutcome.unavailable;
    final verifier = await _vault.read(_kBiometricVerifier);
    if (verifier == null) return BiometricOutcome.unavailable;
    try {
      final secret = await _biometrics.readSecret();
      if (secret == null) {
        final label = state.biometricKind.label;
        await disableBiometrics();
        state = state.copyWith(
          notice: '$label settings changed on this device. Enter your PIN, '
              'then turn $label back on in Settings.',
        );
        return BiometricOutcome.invalidated;
      }
      if (!constantTimeEqualsString(PinHasher.digest(secret), verifier)) {
        return BiometricOutcome.failed;
      }
      await _clearFailures();
      state = state.copyWith(
        status: unlock ? AuthStatus.unlocked : null,
        failedAttempts: 0,
        clearLockout: true,
        clearNotice: true,
      );
      return BiometricOutcome.success;
    } on BiometricCancelled {
      return BiometricOutcome.cancelled;
    } on BiometricUnavailable {
      return BiometricOutcome.unavailable;
    }
  }

  // Biometric enrolment -------------------------------------------------------

  /// Creates a biometric-bound secret and reads it back once. The read-back
  /// shows the system prompt (and the iOS Face ID permission request the
  /// first time), so the person confirms in context.
  Future<BiometricOutcome> enableBiometrics() async {
    if (!state.biometricsAvailable) return BiometricOutcome.unavailable;
    final secret = PinHasher.randomToken();
    try {
      await _biometrics.storeSecret(secret);
      final readBack = await _biometrics.readSecret();
      if (readBack == null || !constantTimeEqualsString(readBack, secret)) {
        await _biometrics.clear();
        return BiometricOutcome.failed;
      }
    } on BiometricCancelled {
      await _biometrics.clear();
      return BiometricOutcome.cancelled;
    } on BiometricUnavailable {
      await _biometrics.clear();
      return BiometricOutcome.unavailable;
    }
    await _vault.write(_kBiometricVerifier, PinHasher.digest(secret));
    state = state.copyWith(biometricsEnabled: true, clearNotice: true);
    return BiometricOutcome.success;
  }

  Future<void> disableBiometrics() async {
    await _biometrics.clear();
    await _vault.delete(_kBiometricVerifier);
    state = state.copyWith(biometricsEnabled: false);
  }

  // Session -----------------------------------------------------------------

  void lock() {
    if (state.status == AuthStatus.unlocked) {
      state = state.copyWith(status: AuthStatus.locked);
    }
  }

  void clearNotice() => state = state.copyWith(clearNotice: true);

  /// Changes the PIN after confirming the current one.
  Future<PinOutcome> changePin(String current, String next) async {
    final outcome = await confirmPin(current);
    if (outcome is PinAccepted) await createPin(next);
    return outcome;
  }

  /// Removes the PIN, the biometric secret, preferences and all ledger data
  /// from this device.
  Future<void> eraseEverything() async {
    await _vault.deleteAll();
    await _biometrics.clear();
    await ref.read(ledgerRepositoryProvider).eraseAll();
    await ref.read(preferencesProvider.notifier).reset();
    ref.invalidate(ledgerProvider);
    state = AuthState(
      status: AuthStatus.needsSetup,
      biometricKind: state.biometricKind,
    );
  }
}

final authProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);
