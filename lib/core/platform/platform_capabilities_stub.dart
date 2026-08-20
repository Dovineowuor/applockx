/// Web and unsupported platform stub — no native bridge available.
class PlatformCapabilities {
  PlatformCapabilities._();

  static bool get isAndroid => false;
  static bool get isIOS => false;
  static bool get isLinux => false;
  static bool get isWindows => false;
  static bool get isMacOS => false;
  static bool get isDesktop => false;

  // ── App control capabilities ───────────────────────────────────────

  static bool get supportsAppForegroundDetection => false;
  static bool get appLockRequiresScreenTimeAuthorization => false;
  static bool get supportsAppEnumeration => false;
  static bool get supportsNotificationPrivacy => false;
  static bool get supportsDeviceOwnerMode => false;

  // ── Core capabilities ──────────────────────────────────────────────

  static bool get supportsCoreSecurityFeatures => true;
  static bool get supportsFileProtection => false;
  static bool get supportsBiometrics => false;

  // ── Permission-specific capabilities ───────────────────────────────

  static bool get hasAccessibilitySettings => false;
  static bool get hasNotificationListenerSettings => false;
  static bool get hasUsageStatsSettings => false;
  static bool get supportsForegroundEnforcement => false;
}
