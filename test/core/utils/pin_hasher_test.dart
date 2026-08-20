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

    test('hash produces consistent output for same input', () {
      final salt = PinHasher.generateSalt();
      final hash1 = PinHasher.hash('1234', salt);
      final hash2 = PinHasher.hash('1234', salt);
      expect(hash1, equals(hash2));
    });

    test('hash produces different output for different PINs', () {
      final salt = PinHasher.generateSalt();
      final hash1 = PinHasher.hash('1234', salt);
      final hash2 = PinHasher.hash('5678', salt);
      expect(hash1, isNot(equals(hash2)));
    });

    test('hash produces different output for different salts', () {
      final salt1 = PinHasher.generateSalt();
      final salt2 = PinHasher.generateSalt();
      final hash1 = PinHasher.hash('1234', salt1);
      final hash2 = PinHasher.hash('1234', salt2);
      expect(hash1, isNot(equals(hash2)));
    });

    test('verify returns true for correct PIN', () {
      final salt = PinHasher.generateSalt();
      final hash = PinHasher.hash('1234', salt);
      expect(PinHasher.verify('1234', salt, hash), isTrue);
    });

    test('verify returns false for incorrect PIN', () {
      final salt = PinHasher.generateSalt();
      final hash = PinHasher.hash('1234', salt);
      expect(PinHasher.verify('5678', salt, hash), isFalse);
    });

    test('verify returns false for wrong salt', () {
      final salt1 = PinHasher.generateSalt();
      final salt2 = PinHasher.generateSalt();
      final hash = PinHasher.hash('1234', salt1);
      expect(PinHasher.verify('1234', salt2, hash), isFalse);
    });
  });
}
