import 'package:local_auth/local_auth.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../activity_logging/data/repositories/activity_log_repository_impl.dart';
import '../../../activity_logging/domain/entities/activity_log_entry.dart';
import '../../../activity_logging/domain/repositories/activity_log_repository.dart';
import '../../../anti_theft/data/repositories/anti_theft_repository_impl.dart';
import '../../../anti_theft/domain/entities/anti_theft_event.dart';
import '../../../anti_theft/domain/repositories/anti_theft_repository.dart';
import '../../domain/entities/auth_state.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDatasource _local;
  final LocalAuthentication _localAuth;
  final ActivityLogRepository _activityLog;
  final AntiTheftRepository _antiTheft;

  AuthRepositoryImpl({
    AuthLocalDatasource? local,
    LocalAuthentication? localAuth,
    ActivityLogRepository? activityLog,
    AntiTheftRepository? antiTheft,
  })  : _local = local ?? AuthLocalDatasource(),
        _localAuth = localAuth ?? LocalAuthentication(),
        _activityLog = activityLog ?? ActivityLogRepositoryImpl(),
        _antiTheft = antiTheft ?? AntiTheftRepositoryImpl();

  Future<void> _log(String message, {ActivityLogSeverity severity = ActivityLogSeverity.info}) async {
    try {
      await _activityLog.append(ActivityLogEntry(
        id: generateLogId(),
        timestamp: DateTime.now(),
        category: ActivityLogCategory.authentication,
        severity: severity,
        message: message,
      ));
    } catch (_) {
      // Logging failure must never block auth operations.
    }
  }

  @override
  Future<AuthState> getAuthState() async {
    final pinConfigured = await _local.hasPin();
    final biometricEnabled = await _local.getBiometricEnabled();
    final passkeyEnabled = await _local.getPasskeyEnabled();
    final failedAttempts = await _local.getFailedAttempts();
    final lockoutUntil = await _local.getLockoutUntil();
    final onboardingCompleted = await _local.isOnboardingCompleted();
    return AuthState(
      trustLevel: TrustLevel.untrusted,
      pinConfigured: pinConfigured,
      biometricEnabled: biometricEnabled,
      passkeyEnabled: passkeyEnabled,
      onboardingCompleted: onboardingCompleted,
      failedAttempts: failedAttempts,
      lockoutUntil: lockoutUntil,
    );
  }

  @override
  Future<void> setupPin(String pin) async {
    await _local.savePin(pin);
    await _log('PIN configured.');
  }

  @override
  Future<bool> verifyPin(String pin) async {
    final ok = await _local.verifyPin(pin);
    await _log(ok ? 'Unlocked via PIN.' : 'Failed PIN attempt.',
        severity: ok ? ActivityLogSeverity.info : ActivityLogSeverity.warning);
    return ok;
  }

  @override
  Future<bool> canCheckBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> verifyBiometric() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!canCheck) return false;
      final ok = await _localAuth.authenticate(
        localizedReason: 'Verify your identity to unlock AppLockX',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
      await _log(ok ? 'Unlocked via biometrics.' : 'Failed biometric attempt.',
          severity: ok ? ActivityLogSeverity.info : ActivityLogSeverity.warning);
      return ok;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> setBiometricEnabled(bool enabled) async {
    await _local.setBiometricEnabled(enabled);
    await _log('Biometric unlock ${enabled ? "enabled" : "disabled"}.');
  }

  @override
  Future<void> setPasskeyEnabled(bool enabled) async {
    await _local.setPasskeyEnabled(enabled);
    await _log('Passkey fallback ${enabled ? "enabled" : "disabled"}.');
  }

  @override
  Future<void> recordFailedAttempt() async {
    final failedAttempts = await _local.getFailedAttempts();
    final newCount = failedAttempts + 1;
    await _local.setFailedAttempts(newCount);
    if (newCount >= AppConstants.maxFailedAttempts) {
      final multiplier = 1 << (newCount - AppConstants.maxFailedAttempts);
      final lockoutUntil = DateTime.now().add(AppConstants.lockoutBaseDuration * multiplier);
      await _local.setLockoutUntil(lockoutUntil);
      await _log(
        '$newCount consecutive failed attempts — lockout applied.',
        severity: ActivityLogSeverity.critical,
      );
      await _antiTheft.recordEvent(AntiTheftEvent(
        id: generateLogId(),
        type: AntiTheftEventType.failedUnlockBurst,
        timestamp: DateTime.now(),
        riskScore: (0.4 + (multiplier * 0.1)).clamp(0.0, 1.0),
        description: '$newCount consecutive failed PIN attempts detected.',
      ));
    }
  }

  @override
  Future<void> resetFailedAttempts() async {
    await _local.setFailedAttempts(0);
    await _local.setLockoutUntil(null);
  }

  @override
  Future<void> completeOnboarding() async {
    await _local.setOnboardingCompleted();
    await _log('Onboarding completed.');
  }

  @override
  Future<void> wipeCredentials() async {
    await _local.wipeAll();
    await _log('Credentials wiped (cold-start recovery).', severity: ActivityLogSeverity.critical);
  }
}
