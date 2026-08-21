import 'package:flutter_test/flutter_test.dart';
import 'package:applockx/core/utils/pin_hasher.dart';

void main() {
  group('PinHasher', () {
    test('generateSalt returns unique 16-byte base64url strings', () {
      final salt1 = PinHasher.generateSalt();
      final salt2 = PinHasher.generateSalt();
      expect(salt1, isNotEmpty);
      expect(salt2, isNotEmpty);
      expect(salt1, isNot(equals(salt2)));
    });

    test('hash produces consistent output for same input', () async {
      final salt = PinHasher.generateSalt();
      final hash1 = await PinHasher.hash('1234', salt);
      final hash2 = await PinHasher.hash('1234', salt);
      expect(hash1, equals(hash2));
    });

    test('hash produces different output for different PINs', () async {
      final salt = PinHasher.generateSalt();
      final hash1 = await PinHasher.hash('1234', salt);
      final hash2 = await PinHasher.hash('5678', salt);
      expect(hash1, isNot(equals(hash2)));
    });

    test('hash produces different output for different salts', () async {
      final salt1 = PinHasher.generateSalt();
      final salt2 = PinHasher.generateSalt();
      final hash1 = await PinHasher.hash('1234', salt1);
      final hash2 = await PinHasher.hash('1234', salt2);
      expect(hash1, isNot(equals(hash2)));
    });

    test('verify returns true for correct PIN', () async {
      final salt = PinHasher.generateSalt();
      final hash = await PinHasher.hash('1234', salt);
      expect(await PinHasher.verify('1234', salt, hash), isTrue);
    });

    test('verify returns false for incorrect PIN', () async {
      final salt = PinHasher.generateSalt();
      final hash = await PinHasher.hash('1234', salt);
      expect(await PinHasher.verify('5678', salt, hash), isFalse);
    });

    test('verify returns false for wrong salt', () async {
      final salt1 = PinHasher.generateSalt();
      final salt2 = PinHasher.generateSalt();
      final hash = await PinHasher.hash('1234', salt1);
      expect(await PinHasher.verify('1234', salt2, hash), isFalse);
    });
  });
}
