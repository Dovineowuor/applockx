import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../constants/app_constants.dart';
import '../errors/failures.dart';
import '../platform/web/web_permission_service.dart';

/// Native Security Bridge — wraps a single MethodChannel + EventChannel.
///
/// On Android/iOS/macOS/Windows/Linux the native side handles all platform
/// differences. On web, browser APIs are used via dart:js_interop.
class MethodChannelService {
  MethodChannelService._internal();
  static final MethodChannelService instance = MethodChannelService._internal();

  static const MethodChannel _channel =
      MethodChannel(AppConstants.securityBridgeChannel);
  static const EventChannel _accessibilityEvents =
      EventChannel(AppConstants.accessibilityEventChannel);

  /// Whether a native handler is registered for this channel.
  /// On desktop/web this will be false — all calls become no-ops.
  static bool _bridgeAvailable = true;

  /// Stream of foreground-app-change events from the native
  /// AccessibilityService. On unsupported platforms, emits nothing.
  Stream<dynamic> get foregroundAppStream {
    if (!_bridgeAvailable) return const Stream.empty();
    return _accessibilityEvents.receiveBroadcastStream();
  }

  // ── Status checks ──────────────────────────────────────────────────

  Future<bool> isAccessibilityServiceEnabled() async {
    return (await _invoke<bool>('isAccessibilityServiceEnabled', false)) ?? false;
  }

  Future<bool> isDeviceOwner() async {
    return (await _invoke<bool>('isDeviceOwner', false)) ?? false;
  }

  Future<bool> isNotificationAccessGranted() async {
    return (await _invoke<bool>('isNotificationAccessGranted', false)) ?? false;
  }

  Future<bool> isTamperDetected() async {
    return (await _invoke<bool>('isTamperDetected', false)) ?? false;
  }

  Future<bool> isUsageStatsPermissionGranted() async {
    return (await _invoke<bool>('isUsageStatsPermissionGranted', false)) ?? false;
  }

  Future<bool> isOverlayPermissionGranted() async {
    return (await _invoke<bool>('isOverlayPermissionGranted', false)) ?? false;
  }

  // ── iOS status checks ──────────────────────────────────────────────

  Future<bool> isBiometricAvailable() async {
    return (await _invoke<bool>('isBiometricAvailable', false)) ?? false;
  }

  Future<bool> isPhotoLibraryAccessGranted() async {
    return (await _invoke<bool>('isPhotoLibraryAccessGranted', false)) ?? false;
  }

  Future<bool> isIosNotificationPermissionGranted() async {
    return (await _invoke<bool>('isIosNotificationPermissionGranted', false)) ?? false;
  }

  // ── macOS status checks ────────────────────────────────────────────

  Future<bool> isFullDiskAccessGranted() async {
    return (await _invoke<bool>('isFullDiskAccessGranted', false)) ?? false;
  }

  // ── Windows status checks ──────────────────────────────────────────

  Future<bool> isWindowsHelloAvailable() async {
    return (await _invoke<bool>('isWindowsHelloAvailable', false)) ?? false;
  }

  Future<bool> isWindowsNotificationGranted() async {
    return (await _invoke<bool>('isWindowsNotificationGranted', false)) ?? false;
  }

  // ── Linux status checks ────────────────────────────────────────────

  Future<bool> isKeyringAvailable() async {
    return (await _invoke<bool>('isKeyringAvailable', false)) ?? false;
  }

  Future<bool> isLinuxNotificationGranted() async {
    return (await _invoke<bool>('isLinuxNotificationGranted', false)) ?? false;
  }

  // ── Web status checks ──────────────────────────────────────────────

  Future<bool> isWebNotificationGranted() async {
    if (kIsWeb) {
      return await WebPermissionService.isNotificationPermissionGranted();
    }
    return (await _invoke<bool>('isWebNotificationGranted', false)) ?? false;
  }

  // ── Permission request actions ─────────────────────────────────────

  Future<bool> requestDeviceAdmin() async {
    return (await _invoke<bool>('requestDeviceAdmin', false)) ?? false;
  }

  Future<void> openAccessibilitySettings() async {
    await _invoke<void>('openAccessibilitySettings', null);
  }

  Future<void> openNotificationListenerSettings() async {
    await _invoke<void>('openNotificationListenerSettings', null);
  }

  Future<void> openUsageStatsSettings() async {
    await _invoke<void>('openUsageStatsSettings', null);
  }

  Future<void> openOverlaySettings() async {
    await _invoke<void>('openOverlaySettings', null);
  }

  // ── iOS permission requests ────────────────────────────────────────

  Future<bool> requestBiometric() async {
    return (await _invoke<bool>('requestBiometric', false)) ?? false;
  }

  Future<void> requestIosNotificationPermission() async {
    await _invoke<void>('requestIosNotificationPermission', null);
  }

  Future<void> requestPhotoLibraryPermission() async {
    await _invoke<void>('requestPhotoLibraryPermission', null);
  }

  Future<void> requestScreenTimePermission() async {
    await _invoke<void>('requestScreenTimePermission', null);
  }

  // ── macOS permission requests ──────────────────────────────────────

  Future<void> openFullDiskAccessSettings() async {
    await _invoke<void>('openFullDiskAccessSettings', null);
  }

  Future<void> openMacosAccessibilitySettings() async {
    await _invoke<void>('openMacosAccessibilitySettings', null);
  }

  // ── Windows permission requests ────────────────────────────────────

  Future<void> requestWindowsNotificationPermission() async {
    await _invoke<void>('requestWindowsNotificationPermission', null);
  }

  // ── Linux permission requests ──────────────────────────────────────

  Future<void> requestKeyringAccess() async {
    await _invoke<void>('requestKeyringAccess', null);
  }

  Future<void> requestLinuxNotificationPermission() async {
    await _invoke<void>('requestLinuxNotificationPermission', null);
  }

  // ── Web permission requests ────────────────────────────────────────

  Future<bool> requestWebNotificationPermission() async {
    if (kIsWeb) {
      return await WebPermissionService.requestNotificationPermission();
    }
    return (await _invoke<bool>('requestWebNotificationPermission', false)) ?? false;
  }

  // ── Enforcement actions ────────────────────────────────────────────

  Future<void> setAppRestriction(String packageName, bool restricted) async {
    await _invoke<void>('setAppRestriction', null, {
      'packageName': packageName,
      'restricted': restricted,
    });
  }

  Future<void> setUninstallProtection(bool enabled) async {
    await _invoke<void>('setUninstallProtection', null, {'enabled': enabled});
  }

  Future<void> startForegroundEnforcementService({int lockedCount = 0, double riskScore = 0.0}) async {
    await _invoke<void>('startForegroundEnforcementService', null, {
      'locked_count': lockedCount,
      'risk_score': riskScore,
    });
  }

  Future<List<String>> getInstalledPackages() async {
    return (await _invoke<List<String>>('getInstalledPackages', [])) ?? [];
  }

  // ── Generic invoke with graceful degradation ───────────────────────

  /// Generic invoke that gracefully degrades when no native handler exists.
  Future<T?> _invoke<T>(
    String method,
    T defaultValue, [
    Map<String, dynamic>? arguments,
  ]) async {
    if (!_bridgeAvailable) return defaultValue;
    try {
      final result = await _channel.invokeMethod<T>(method, arguments);
      return result ?? defaultValue;
    } on MissingPluginException {
      // No native handler — desktop/web. Cache to skip future calls.
      _bridgeAvailable = false;
      debugPrint('MethodChannelService: no native handler for $method, using default');
      return defaultValue;
    } on PlatformException catch (e) {
      throw PlatformBridgeFailure(e.message ?? '$method failed');
    }
  }
}
