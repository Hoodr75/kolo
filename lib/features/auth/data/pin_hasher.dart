import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Stores the app PIN as a salted PBKDF2-HMAC-SHA256 hash, never as plain
/// text. The record format is `pbkdf2-sha256$<iterations>$<salt>$<hash>`, so
/// the iteration count can rise later without breaking existing PINs.
///
/// A six-digit PIN is low-entropy, so hashing alone can't stop an offline
/// guess. It is defence in depth. The real protection is that the record
/// lives in the hardware-backed Keychain or Keystore, plus the attempt limits
/// in LockoutPolicy. With a backend, verification moves server-side (see
/// docs/SECURITY.md).
abstract final class PinHasher {
  static const _scheme = 'pbkdf2-sha256';

  /// Lower on the web, where hashing runs on the UI thread.
  static int get defaultIterations =>
      testIterations ?? (kIsWeb ? 20000 : 120000);

  /// Tests use a low count and hash on the calling isolate.
  @visibleForTesting
  static int? testIterations;

  static Future<Uint8List> _run((String, Uint8List, int) args) =>
      testIterations != null
      ? Future.value(_derive(args))
      : compute(_derive, args);

  static Future<String> hash(String pin, {int? iterations}) async {
    final salt = randomBytes(16);
    final rounds = iterations ?? defaultIterations;
    final key = await _run((pin, salt, rounds));
    return '$_scheme\$$rounds\$${base64Encode(salt)}\$${base64Encode(key)}';
  }

  static Future<bool> verify(String pin, String record) async {
    final parts = record.split(r'$');
    if (parts.length != 4 || parts[0] != _scheme) return false;
    final rounds = int.tryParse(parts[1]);
    if (rounds == null || rounds < 1) return false;
    final Uint8List salt, expected;
    try {
      salt = base64Decode(parts[2]);
      expected = base64Decode(parts[3]);
    } on FormatException {
      return false;
    }
    final actual = await _run((pin, salt, rounds));
    return constantTimeEquals(actual, expected);
  }

  /// SHA-256 hex digest, used to verify the biometric secret without
  /// storing the secret itself outside the biometric-protected item.
  static String digest(String value) =>
      sha256.convert(utf8.encode(value)).toString();

  static Uint8List randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }

  static String randomToken([int bytes = 32]) =>
      base64UrlEncode(randomBytes(bytes));
}

Uint8List _derive((String, Uint8List, int) args) {
  final (pin, salt, rounds) = args;
  return pbkdf2Sha256(utf8.encode(pin), salt, rounds, 32);
}

/// PBKDF2 (RFC 8018) with HMAC-SHA256.
@visibleForTesting
Uint8List pbkdf2Sha256(
  List<int> password,
  List<int> salt,
  int iterations,
  int keyLength,
) {
  final hmac = Hmac(sha256, password);
  const hashLength = 32;
  final blocks = (keyLength + hashLength - 1) ~/ hashLength;
  final out = BytesBuilder(copy: false);
  for (var block = 1; block <= blocks; block++) {
    final blockIndex = Uint8List(4)
      ..buffer.asByteData().setUint32(0, block, Endian.big);
    var u = hmac.convert([...salt, ...blockIndex]).bytes;
    final t = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < hashLength; j++) {
        t[j] ^= u[j];
      }
    }
    out.add(t);
  }
  return Uint8List.sublistView(out.takeBytes(), 0, keyLength);
}

/// Compares without exiting early, so timing reveals nothing about where
/// two values first differ.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

bool constantTimeEqualsString(String a, String b) =>
    constantTimeEquals(utf8.encode(a), utf8.encode(b));
