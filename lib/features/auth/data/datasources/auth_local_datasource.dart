import '../../../../core/constants/app_constants.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/pin_hasher.dart';

/// Local datasource backing the Authentication Engine. All reads/writes go
/// through SecureStorageService (Android Keystore-backed).
class AuthLocalDatasource {
  final SecureStorageService _storage;
  AuthLocalDatasource({SecureStorageService? storage})
      : _storage = storage ?? SecureStorageService.instance;

  Future<bool> hasPin() => _storage.containsKey(AppConstants.keyPinHash);

  Future<void> savePin(String pin) async {
    final salt = PinHasher.generateSalt();
    final hash = await PinHasher.hash(pin, salt);
    await _storage.write(AppConstants.keyPinSalt, salt);
    await _storage.write(AppConstants.keyPinHash, hash);
  }

  Future<bool> verifyPin(String pin) async {
    final salt = await _storage.read(AppConstants.keyPinSalt);
    final expectedHash = await _storage.read(AppConstants.keyPinHash);
    if (salt == null || expectedHash == null) return false;
    return await PinHasher.verify(pin, salt, expectedHash);
  }

  Future<bool> getBiometricEnabled() async {
    final v = await _storage.read(AppConstants.keyBiometricEnabled);
    return v == 'true';
  }

  Future<void> setBiometricEnabled(bool enabled) =>
      _storage.write(AppConstants.keyBiometricEnabled, enabled.toString());

  Future<bool> getPasskeyEnabled() async {
    final v = await _storage.read(AppConstants.keyPasskeyEnabled);
    return v == 'true';
  }

  Future<void> setPasskeyEnabled(bool enabled) =>
      _storage.write(AppConstants.keyPasskeyEnabled, enabled.toString());

  Future<int> getFailedAttempts() async {
    final v = await _storage.read(AppConstants.keyFailedAttempts);
    return v != null ? (int.tryParse(v) ?? 0) : 0;
  }

  Future<void> setFailedAttempts(int count) =>
      _storage.write(AppConstants.keyFailedAttempts, count.toString());

  Future<DateTime?> getLockoutUntil() async {
    final v = await _storage.read(AppConstants.keyLockoutUntil);
    if (v == null) return null;
    final ms = int.tryParse(v);
    return ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  Future<void> setLockoutUntil(DateTime? time) async {
    if (time == null) {
      await _storage.delete(AppConstants.keyLockoutUntil);
    } else {
      await _storage.write(AppConstants.keyLockoutUntil, time.millisecondsSinceEpoch.toString());
    }
  }

  Future<bool> isOnboardingCompleted() async {
    final v = await _storage.read(AppConstants.keyOnboardingCompleted);
    return v == 'true';
  }

  Future<void> setOnboardingCompleted() =>
      _storage.write(AppConstants.keyOnboardingCompleted, 'true');

  Future<void> wipeAll() => _storage.deleteAll();
}
