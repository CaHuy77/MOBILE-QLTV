import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';

class PasswordHasher {
  PasswordHasher._();

  static const int iterations = 600000;
  static const int saltLength = 16;

  static Future<List<int>> _deriveKey(
    String password,
    List<int> salt,
    int rounds,
  ) => Isolate.run(() async {
    final algorithm = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: rounds,
      bits: 256,
    );

    final key = await algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );

    return key.extractBytes();
  });

  // Tao mat khau bam moi
  static Future<String> hash(String password) async {
    final random = Random.secure();

    final salt = List<int>.generate(saltLength, (_) => random.nextInt(256));

    final key = await _deriveKey(password, salt, iterations);

    return [
      'pbkdf2_sha256',
      iterations.toString(),
      base64Encode(salt),
      base64Encode(key),
    ].join('\$');
  }

  // So sanh du lieu bam
  static bool _secureEquals(List<int> first, List<int> second) {
    if (first.length != second.length) {
      return false;
    }

    var difference = 0;

    for (var i = 0; i < first.length; i++) {
      difference |= first[i] ^ second[i];
    }

    return difference == 0;
  }

  // Kiem tra mat khau
  static Future<bool> verify(String password, String storedHash) async {
    // Ho tro mat khau SHA-256 tu Database V1
    if (isLegacyHash(storedHash)) {
      final legacyHash = crypto.sha256
          .convert(utf8.encode(password))
          .toString();

      return _secureEquals(
        utf8.encode(legacyHash),
        utf8.encode(storedHash.toLowerCase()),
      );
    }

    try {
      final parts = storedHash.split('\$');

      if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') {
        return false;
      }

      final rounds = int.parse(parts[1]);

      if (rounds <= 0 || rounds > 2000000) {
        return false;
      }

      final salt = base64Decode(parts[2]);
      final expectedHash = base64Decode(parts[3]);

      if (salt.length != saltLength || expectedHash.length != 32) {
        return false;
      }

      final actualHash = await _deriveKey(password, salt, rounds);

      return _secureEquals(actualHash, expectedHash);
    } on FormatException {
      return false;
    }
  }

  // Nhan dien mat khau cu
  static bool isLegacyHash(String value) {
    return RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(value);
  }

  static bool hasSupportedFormat(String value) {
    if (isLegacyHash(value)) return true;
    try {
      final parts = value.split('\$');
      if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') return false;
      final rounds = int.tryParse(parts[1]) ?? 0;
      return rounds > 0 &&
          rounds <= 2000000 &&
          base64Decode(parts[2]).length == saltLength &&
          base64Decode(parts[3]).length == 32;
    } on FormatException {
      return false;
    }
  }

  // Kiem tra co can nang cap mat khau khong
  static bool needsRehash(String value) {
    if (isLegacyHash(value)) {
      return true;
    }

    final parts = value.split('\$');

    if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') {
      return true;
    }

    return (int.tryParse(parts[1]) ?? 0) < iterations;
  }
}
