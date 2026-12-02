import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/domain/pin_policy.dart';

/// Shared wording for PIN errors: what happened, then what to do.
abstract final class PinMessages {
  static String rejected(PinRejected r) {
    if (r.lockedUntil != null) return 'Incorrect PIN. Too many attempts.';
    final left = r.attemptsBeforeErase;
    if (left <= LockoutPolicy.warnWhenRemaining) {
      return left == 1
          ? 'Incorrect PIN. One more incorrect PIN will erase Kolo’s data on this device.'
          : 'Incorrect PIN. $left more incorrect PINs will erase Kolo’s data on this device.';
    }
    return 'Incorrect PIN. Try again.';
  }

  static String lockedOut(DateTime until, DateTime now) =>
      'Too many attempts. Try again in ${remaining(until.difference(now))}.';

  static String remaining(Duration d) {
    if (d.isNegative) return '0:00';
    if (d.inHours >= 1) {
      final h = d.inHours;
      return h == 1 ? '1 hour' : '$h hours';
    }
    if (d.inMinutes >= 5) return '${(d.inSeconds / 60).ceil()} minutes';
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
