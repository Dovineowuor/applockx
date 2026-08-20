/// Global constants aligned with the AppLockX FSD (v1.0).
class AppConstants {
  AppConstants._();

  static const String appName = 'AppLockX';

  // Auth
  static const int pinMinLength = 4;
  static const int pinMaxLength = 8;
  static const int maxFailedAttempts = 5;
  static const Duration lockoutBaseDuration = Duration(seconds: 30);

  // Session
  static const Duration defaultSessionTrust = Duration(minutes: 5);
  static const Duration idleReauthThreshold = Duration(minutes: 15);

  // Storage keys (FlutterSecureStorage)
  static const String keyPinHash = 'auth_pin_hash';
  static const String keyPinSalt = 'auth_pin_salt';
  static const String keyBiometricEnabled = 'auth_biometric_enabled';
  static const String keyPasskeyEnabled = 'auth_passkey_enabled';
  static const String keyDeviceIdentity = 'device_identity';
  static const String keyLockedApps = 'app_lock_locked_apps';
  static const String keyPolicySet = 'policy_active_set';
  static const String keySessionToken = 'session_token';
  static const String keyUninstallProtectionEnabled = 'dpc_uninstall_protection_enabled';
  static const String keyFailedAttempts = 'auth_failed_attempts';
  static const String keyLockoutUntil = 'auth_lockout_until';
  static const String keyOnboardingCompleted = 'onboarding_completed';

  // Native MethodChannel
  static const String securityBridgeChannel = 'com.applockx.app/security_bridge';
  static const String accessibilityEventChannel = 'com.applockx.app/accessibility_events';

  // Risk scoring thresholds (Anti-Theft / adaptive auth)
  static const double riskThresholdCaution = 0.4;
  static const double riskThresholdCritical = 0.7;
}
