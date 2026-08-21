import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';

/// Argon2id PIN hashing with salt.
///
/// Uses the `cryptography` package for high-security key derivation.
class PinHasher {
  PinHasher._();

  static const int _parallelism = 1;
  static const int _memory = 10000; // 10MB in KB blocks
  static const int _iterations = 3;
  static const int _hashLength = 32;

  static String generateSalt() {
    final random = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Url.encode(saltBytes);
  }

  /// Argon2id key derivation.
  static Future<String> hash(String pin, String salt) async {
    final saltBytes = base64Url.decode(salt);
    final pinBytes = utf8.encode(pin);

    final algorithm = Argon2id(
      parallelism: _parallelism,
      memory: _memory,
      iterations: _iterations,
      hashLength: _hashLength,
    );

    final derivedKey = await algorithm.deriveKey(
      secretKey: SecretKey(pinBytes),
      nonce: saltBytes,
    );

    final hashBytes = await derivedKey.extractBytes();
    return base64Url.encode(hashBytes);
  }

  /// Constant-time comparison to prevent timing side-channel attacks.
  static Future<bool> verify(String pin, String salt, String expectedHash) async {
    final computed = await hash(pin, salt);
    final computedBytes = base64Url.decode(computed);
    final expectedBytes = base64Url.decode(expectedHash);
    if (computedBytes.length != expectedBytes.length) return false;
    var result = 0;
    for (var i = 0; i < computedBytes.length; i++) {
      result |= computedBytes[i] ^ expectedBytes[i];
    }
    return result == 0;
  }
}

