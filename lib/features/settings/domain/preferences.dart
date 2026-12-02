import 'package:flutter/foundation.dart';

enum AutoLock {
  immediately(Duration.zero, 'Immediately', 'Immediately'),
  thirtySeconds(Duration(seconds: 30), 'After 30 seconds', '30 seconds'),
  oneMinute(Duration(minutes: 1), 'After 1 minute', '1 minute'),
  fiveMinutes(Duration(minutes: 5), 'After 5 minutes', '5 minutes');

  const AutoLock(this.delay, this.label, this.shortLabel);
  final Duration delay;
  final String label;

  /// For the Settings row.
  final String shortLabel;
}

/// Non-sensitive preferences. They live in normal app storage, not the
/// Keychain, so they can be read before unlock (for example, whether to hide
/// amounts on the lock-screen greeting).
@immutable
class Preferences {
  const Preferences({
    this.hideAmounts = false,
    this.autoLock = AutoLock.thirtySeconds,
    this.periodStartDay = 25,
  });

  final bool hideAmounts;
  final AutoLock autoLock;

  /// The day of the month a budget period starts. Defaults to the 25th,
  /// when many salaries in Nigeria are paid.
  final int periodStartDay;

  /// Locks after this much inactivity even while the app is open.
  static const idleTimeout = Duration(minutes: 5);

  Preferences copyWith(
          {bool? hideAmounts, AutoLock? autoLock, int? periodStartDay}) =>
      Preferences(
        hideAmounts: hideAmounts ?? this.hideAmounts,
        autoLock: autoLock ?? this.autoLock,
        periodStartDay: periodStartDay ?? this.periodStartDay,
      );
}
