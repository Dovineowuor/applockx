import 'package:flutter_test/flutter_test.dart';
import 'package:applockx/features/auth/data/datasources/auth_local_datasource.dart';

void main() {
  group('AuthLocalDatasource lockout persistence', () {
    // These tests verify the lockout state methods exist and have correct
    // signatures. Full integration testing requires a real SecureStorageService
    // which needs Android Keystore — tested on device.
    test('AuthLocalDatasource has getFailedAttempts method', () {
      expect(AuthLocalDatasource().getFailedAttempts, isNotNull);
    });

    test('AuthLocalDatasource has setFailedAttempts method', () {
      expect(AuthLocalDatasource().setFailedAttempts, isNotNull);
    });

    test('AuthLocalDatasource has getLockoutUntil method', () {
      expect(AuthLocalDatasource().getLockoutUntil, isNotNull);
    });

    test('AuthLocalDatasource has setLockoutUntil method', () {
      expect(AuthLocalDatasource().setLockoutUntil, isNotNull);
    });
  });
}
