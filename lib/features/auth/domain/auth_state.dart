
import 'package:flutter/foundation.dart';
import 'package:kolo/features/auth/domain/pin_policy.dart';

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

/// Which biometric the device offers, named the way the platform names it.
enum BiometricKind {
  none(''),
  faceId('Face ID'),
  touchId('Touch ID'),
  face('Face Unlock'),
  fingerprint('Fingerprint'),
  generic('Biometrics');

  const BiometricKind(this.label);
  final String label;

  bool get isFace => this == faceId || this == face;
}
