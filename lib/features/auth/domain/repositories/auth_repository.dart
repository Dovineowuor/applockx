import '../entities/auth_state.dart';

/// Authentication Engine contract — PIN, biometrics, passkeys.
/// Session tokens issued here are bound to device identity + expiration,
/// per the whitepaper's Security Model.
abstract class AuthRepository {
  Future<AuthState> getAuthState();
  Future<void> setupPin(String pin);
  Future<bool> verifyPin(String pin);
  Future<bool> canCheckBiometrics();
  Future<bool> verifyBiometric();
  Future<void> setBiometricEnabled(bool enabled);
  Future<void> setPasskeyEnabled(bool enabled);
  Future<void> recordFailedAttempt();
  Future<void> resetFailedAttempts();
  Future<void> completeOnboarding();
  Future<void> wipeCredentials(); // cold-start recovery path
}
