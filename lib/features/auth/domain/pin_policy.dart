

/// Rules for choosing an app PIN.
///
/// A six-digit PIN has one million combinations. Rejecting the most-guessed
/// patterns (repeats, runs, common choices) removes the PINs an attacker
/// tries first. Throttling in [LockoutPolicy] limits the rest.
enum PinIssue { wrongLength, notDigits, repeated, sequential, common }

abstract final class PinPolicy {
  static const length = 6;

  static const _common = {
    '123123', '121212', '112233', '101010', '696969', '123321', '159753',
    '147258', '789456', '852456', '520520', '000123', '100200', '202020',
    '232323', '010203', '102030',
  };

  static PinIssue? check(String pin) {
    if (pin.length != length) return PinIssue.wrongLength;
    if (!RegExp(r'^\d+$').hasMatch(pin)) return PinIssue.notDigits;
    if (pin.split('').toSet().length == 1) return PinIssue.repeated;
    if (_isRun(pin, 1) || _isRun(pin, -1)) return PinIssue.sequential;
    if (_common.contains(pin)) return PinIssue.common;
    return null;
  }

  static bool _isRun(String pin, int step) {
    for (var i = 1; i < pin.length; i++) {
      final prev = pin.codeUnitAt(i - 1) - 48;
      final cur = pin.codeUnitAt(i) - 48;
      if ((prev + step) % 10 != cur) return false;
    }
    return true;
  }

  static String message(PinIssue issue) => switch (issue) {
        PinIssue.wrongLength => 'Enter $length digits.',
        PinIssue.notDigits => 'Use numbers only.',
        PinIssue.repeated =>
          'Avoid repeating one digit. Choose a PIN that’s harder to guess.',
        PinIssue.sequential =>
          'Avoid a run of numbers like 123456. Choose a PIN that’s harder to guess.',
        PinIssue.common =>
          'That PIN is too common. Choose one that’s harder to guess.',
      };
}

/// Escalating waits after wrong PINs, then local data is erased.
///
/// The first four mistakes are free, which covers typos. After that each
/// mistake adds a longer wait. The tenth mistake erases Kolo's data on this
/// device; the person sets the app up again.
abstract final class LockoutPolicy {
  static const maxAttempts = 10;

  static Duration? waitAfter(int failures) => switch (failures) {
        <= 4 => null,
        5 => const Duration(seconds: 30),
        6 => const Duration(minutes: 1),
        7 => const Duration(minutes: 5),
        8 => const Duration(minutes: 15),
        _ => const Duration(hours: 1),
      };

  static int attemptsBeforeErase(int failures) =>
      (maxAttempts - failures).clamp(0, maxAttempts);

  /// Start warning about erasure when this few attempts remain.
  static const warnWhenRemaining = 3;
}
