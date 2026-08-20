import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// PBKDF2-HMAC-SHA256 PIN hashing with salt.
///
/// Uses the `crypto` package's Hmac for proper key derivation.
/// Swap for native Argon2id when a platform plugin becomes available.
class PinHasher {
  PinHasher._();

  static const int _iterations = 100000;
  static const int _keyLength = 32;

  static String generateSalt() {
    final random = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Url.encode(saltBytes);
  }

  /// PBKDF2-HMAC-SHA256 key derivation.
  static String hash(String pin, String salt) {
    final saltBytes = base64Url.decode(salt);
    final passwordBytes = utf8.encode(pin);
    final key = _pbkdf2(passwordBytes, saltBytes, _iterations, _keyLength);
    return base64Url.encode(key);
  }

  static Uint8List _pbkdf2(List<int> password, List<int> salt, int iterations, int keyLength) {
    final result = Uint8List(keyLength);
    final blocksNeeded = (keyLength / 32).ceil();

    for (var blockIndex = 0; blockIndex < blocksNeeded; blockIndex++) {
      final blockOffset = blockIndex * 32;
      final blockLength = min(32, keyLength - blockOffset);

      // U1 = HMAC(password, salt || INT_32_BE(blockIndex + 1))
      final blockInput = Uint8List(salt.length + 4);
      blockInput.setRange(0, salt.length, salt);
      blockInput[salt.length] = ((blockIndex + 1) >> 24) & 0xff;
      blockInput[salt.length + 1] = ((blockIndex + 1) >> 16) & 0xff;
      blockInput[salt.length + 2] = ((blockIndex + 1) >> 8) & 0xff;
      blockInput[salt.length + 3] = (blockIndex + 1) & 0xff;

      var u = Hmac(sha256, password).convert(blockInput).bytes;
      final xorResult = List<int>.from(u);

      for (var i = 1; i < iterations; i++) {
        u = Hmac(sha256, password).convert(u).bytes;
        for (var j = 0; j < u.length; j++) {
          xorResult[j] ^= u[j];
        }
      }

      result.setRange(blockOffset, blockOffset + blockLength, xorResult);
    }

    return result;
  }

  /// Constant-time comparison to prevent timing side-channel attacks.
  static bool verify(String pin, String salt, String expectedHash) {
    final computed = hash(pin, salt);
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
