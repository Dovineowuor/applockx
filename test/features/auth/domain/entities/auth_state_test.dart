import 'package:flutter_test/flutter_test.dart';
import 'package:applockx/features/auth/domain/entities/auth_state.dart';

void main() {
  group('AuthState', () {
    test('isLockedOut returns false when lockoutUntil is null', () {
      const state = AuthState();
      expect(state.isLockedOut, isFalse);
    });

    test('isLockedOut returns false when lockoutUntil is in the past', () {
      final state = AuthState(
        lockoutUntil: DateTime.now().subtract(const Duration(seconds: 1)),
      );
      expect(state.isLockedOut, isFalse);
    });

    test('isLockedOut returns true when lockoutUntil is in the future', () {
      final state = AuthState(
        lockoutUntil: DateTime.now().add(const Duration(seconds: 30)),
      );
      expect(state.isLockedOut, isTrue);
    });

    test('copyWith preserves values when not overridden', () {
      const original = AuthState(
        trustLevel: TrustLevel.trusted,
        pinConfigured: true,
        biometricEnabled: true,
        passkeyEnabled: false,
        failedAttempts: 3,
      );
      final copy = original.copyWith();
      expect(copy.trustLevel, equals(TrustLevel.trusted));
      expect(copy.pinConfigured, isTrue);
      expect(copy.biometricEnabled, isTrue);
      expect(copy.passkeyEnabled, isFalse);
      expect(copy.failedAttempts, equals(3));
    });

    test('copyWith overrides specified values', () {
      const original = AuthState(
        trustLevel: TrustLevel.untrusted,
        failedAttempts: 0,
      );
      final copy = original.copyWith(
        trustLevel: TrustLevel.trusted,
        failedAttempts: 5,
      );
      expect(copy.trustLevel, equals(TrustLevel.trusted));
      expect(copy.failedAttempts, equals(5));
    });

    test('copyWith with no lockoutUntil clears it', () {
      final original = AuthState(
        lockoutUntil: DateTime.now().add(const Duration(seconds: 30)),
      );
      final copy = original.copyWith();
      // copyWith without lockoutUntil arg clears it (intentional security design)
      expect(copy.lockoutUntil, isNull);
    });

    test('equatable comparison works', () {
      const a = AuthState(
        trustLevel: TrustLevel.trusted,
        failedAttempts: 2,
      );
      const b = AuthState(
        trustLevel: TrustLevel.trusted,
        failedAttempts: 2,
      );
      expect(a, equals(b));
    });
  });
}
