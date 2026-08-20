import 'dart:io';

/// Native platform capabilities — used on Android, iOS, Linux, Windows, macOS.
class PlatformCapabilities {
  PlatformCapabilities._();

  static bool get isAndroid => Platform.isAndroid;
  static bool get isIOS => Platform.isIOS;
  static bool get isLinux => Platform.isLinux;
  static bool get isWindows => Platform.isWindows;
  static bool get isMacOS => Platform.isMacOS;

  static bool get isDesktop =>
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;

  // ── App control capabilities ───────────────────────────────────────

  /// Per-app locking with foreground detection.
  /// Android: AccessibilityService.
  /// iOS: Screen Time API (requires entitlement).
  /// Desktop/Web: not supported.
  static bool get supportsAppForegroundDetection => isAndroid;

  /// Whether iOS app-blocking requires Screen Time authorization.
  static bool get appLockRequiresScreenTimeAuthorization => isIOS;

  /// Enumerating installed apps by package name.
  /// Android: PackageManager. Others: not available.
  static bool get supportsAppEnumeration => isAndroid;

  /// Reading/masking another app's notifications.
  /// Android: NotificationListenerService. Others: not available.
  static bool get supportsNotificationPrivacy => isAndroid;

  /// Enterprise device ownership (uninstall protection, app suspension).
  /// Android: DevicePolicyManager. Others: not available.
  static bool get supportsDeviceOwnerMode => isAndroid;

  // ── Core capabilities ──────────────────────────────────────────────

  /// Core features: biometrics, secure storage, local DB, file protection.
  /// Available on all native platforms.
  static bool get supportsCoreSecurityFeatures => true;

  /// File vault protection using filesystem I/O.
  /// Available on all native platforms (Android, iOS, Linux, Windows, macOS).
  static bool get supportsFileProtection => true;

  /// Biometric authentication.
  /// Android: BiometricPrompt. iOS/macOS: LAContext. Windows: Windows Hello.
  /// Linux: not supported by local_auth.
  static bool get supportsBiometrics => !Platform.isLinux;

  // ── Permission-specific capabilities ───────────────────────────────

  /// Android: has a dedicated system settings page for AccessibilityService.
  static bool get hasAccessibilitySettings => isAndroid;

  /// Android: has a dedicated system settings page for NotificationListener.
  static bool get hasNotificationListenerSettings => isAndroid;

  /// Android: has a dedicated system settings page for usage stats access.
  static bool get hasUsageStatsSettings => isAndroid;

  /// Foreground enforcement service (Android-only).
  static bool get supportsForegroundEnforcement => isAndroid;
}
