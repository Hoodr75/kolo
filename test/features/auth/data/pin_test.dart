import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolo/features/auth/data/pin_hasher.dart';
import 'package:kolo/features/auth/domain/pin_policy.dart';

void main() {
  group('PinPolicy', () {
    test('accepts an unremarkable PIN', () {
      expect(PinPolicy.check('480261'), isNull);
    });

    test('rejects wrong length and non-digits', () {
      expect(PinPolicy.check('12345'), PinIssue.wrongLength);
      expect(PinPolicy.check('12a456'), PinIssue.notDigits);
    });

    test('rejects repeats, runs and common PINs', () {
      expect(PinPolicy.check('000000'), PinIssue.repeated);
      expect(PinPolicy.check('123456'), PinIssue.sequential);
      expect(PinPolicy.check('987654'), PinIssue.sequential);
      expect(
        PinPolicy.check('890123'),
        PinIssue.sequential,
        reason: 'wraps 9 → 0',
      );
      expect(PinPolicy.check('121212'), PinIssue.common);
    });
  });

  group('LockoutPolicy', () {
    test('first four mistakes are free, then waits escalate', () {
      for (var i = 1; i <= 4; i++) {
        expect(LockoutPolicy.waitAfter(i), isNull);
      }
      expect(LockoutPolicy.waitAfter(5), const Duration(seconds: 30));
      expect(LockoutPolicy.waitAfter(7), const Duration(minutes: 5));
      expect(LockoutPolicy.waitAfter(9), const Duration(hours: 1));
      expect(LockoutPolicy.attemptsBeforeErase(8), 2);
    });
  });

  group('PBKDF2-HMAC-SHA256', () {
    // Test vectors from RFC 7914 §11 and the widely published SHA-256
    // extension of RFC 6070.
    String derive(String p, String s, int c, int len) => pbkdf2Sha256(
      utf8.encode(p),
      utf8.encode(s),
      c,
      len,
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    test('matches published vectors', () {
      expect(
        derive('password', 'salt', 1, 32),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
      expect(
        derive('password', 'salt', 2, 32),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
      expect(
        derive('password', 'salt', 4096, 32),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      );
      expect(
        derive('passwd', 'salt', 1, 64),
        '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc'
        '49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783',
      );
    });
  });

  group('PinHasher', () {
    setUp(() => PinHasher.testIterations = 50);

    test('verifies the right PIN and rejects others', () async {
      final record = await PinHasher.hash('480261');
      expect(record, startsWith(r'pbkdf2-sha256$50$'));
      expect(await PinHasher.verify('480261', record), isTrue);
      expect(await PinHasher.verify('480262', record), isFalse);
    });

    test('salts every hash', () async {
      expect(
        await PinHasher.hash('480261'),
        isNot(await PinHasher.hash('480261')),
      );
    });

    test('rejects malformed records instead of throwing', () async {
      expect(await PinHasher.verify('480261', 'garbage'), isFalse);
      expect(await PinHasher.verify('480261', r'pbkdf2-sha256$x$a$b'), isFalse);
      expect(
        await PinHasher.verify('480261', r'pbkdf2-sha256$10$!!$!!'),
        isFalse,
      );
    });

    test('constant-time compare', () {
      expect(constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue);
      expect(constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse);
      expect(constantTimeEquals([1, 2], [1, 2, 3]), isFalse);
    });
  });
}
