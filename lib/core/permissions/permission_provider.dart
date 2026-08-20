import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/method_channel_service.dart';
import '../platform/platform_capabilities.dart';
import '../providers.dart';

/// A single permission that can be requested on any platform.
enum AppPermission {
  // ── Android-specific ───────────────────────────────────────────────
  accessibilityService,
  notificationListener,
  deviceAdmin,
  usageStats,
  overlay,

  // ── iOS-specific ───────────────────────────────────────────────────
  faceId,
  screenTime,
  iosNotifications,
  photoLibrary,

  // ── macOS-specific ─────────────────────────────────────────────────
  macosAccessibility,
  fullDiskAccess,
  macosBiometrics,
  macosNotifications,

  // ── Windows-specific ───────────────────────────────────────────────
  windowsHello,
  windowsNotifications,

  // ── Linux-specific ─────────────────────────────────────────────────
  linuxKeyring,
  linuxNotifications,

  // ── Web-specific ───────────────────────────────────────────────────
  webNotifications,
  webStorage,
}

/// Describes a permission: human-readable info + whether it applies here.
class PermissionDescriptor {
  final String title;
  final String description;
  final String platformHint;
  final bool available;

  const PermissionDescriptor({
    required this.title,
    required this.description,
    required this.platformHint,
    required this.available,
  });
}

/// Current grant state of a single permission.
enum PermissionGrantState { granted, denied, unavailable, unknown }

/// Full permission status across all platforms.
class PermissionStatus {
  final Map<AppPermission, PermissionGrantState> _states;

  const PermissionStatus([this._states = const {}]);

  PermissionGrantState operator [](AppPermission p) =>
      _states[p] ?? PermissionGrantState.unknown;

  bool get isFullyGranted => _states.values.every(
      (s) => s == PermissionGrantState.granted || s == PermissionGrantState.unavailable);

  List<AppPermission> get denied => _states.entries
      .where((e) => e.value == PermissionGrantState.denied)
      .map((e) => e.key)
      .toList();
}

/// Returns the [PermissionDescriptor] for a given permission on this platform.
PermissionDescriptor describePermission(AppPermission permission) {
  switch (permission) {
    // ── Android ────────────────────────────────────────────────────────
    case AppPermission.accessibilityService:
      return PermissionDescriptor(
        title: 'Accessibility Service',
        description: 'Detects when a locked app enters the foreground so AppLockX can redirect you.',
        platformHint: 'Android only',
        available: PlatformCapabilities.hasAccessibilitySettings,
      );
    case AppPermission.notificationListener:
      return PermissionDescriptor(
        title: 'Notification Listener',
        description: 'Masks sensitive notification content from locked apps on your lock screen.',
        platformHint: 'Android only',
        available: PlatformCapabilities.hasNotificationListenerSettings,
      );
    case AppPermission.deviceAdmin:
      return PermissionDescriptor(
        title: 'Device Admin',
        description: 'Prevents unauthorized app uninstallation and enables enterprise policies.',
        platformHint: 'Android only',
        available: PlatformCapabilities.supportsDeviceOwnerMode,
      );
    case AppPermission.usageStats:
      return PermissionDescriptor(
        title: 'Usage Stats',
        description: 'Monitors app usage patterns for idle detection and security analytics.',
        platformHint: 'Android only',
        available: PlatformCapabilities.hasUsageStatsSettings,
      );
    case AppPermission.overlay:
      return PermissionDescriptor(
        title: 'Display Over Other Apps',
        description: 'Instantly covers the screen when a locked app is detected, preventing data leaks.',
        platformHint: 'Android only',
        available: PlatformCapabilities.isAndroid,
      );

    // ── iOS ────────────────────────────────────────────────────────────
    case AppPermission.faceId:
      return PermissionDescriptor(
        title: 'Face ID / Touch ID',
        description: 'Quick biometric unlock without re-entering your PIN every time.',
        platformHint: 'iOS, macOS',
        available: PlatformCapabilities.isIOS || PlatformCapabilities.isMacOS,
      );
    case AppPermission.screenTime:
      return PermissionDescriptor(
        title: 'Screen Time',
        description: 'Enables app blocking through Apple\'s FamilyControls framework.',
        platformHint: 'iOS only',
        available: PlatformCapabilities.isIOS,
      );
    case AppPermission.iosNotifications:
      return PermissionDescriptor(
        title: 'Notifications',
        description: 'Shows security alerts and masked notification indicators.',
        platformHint: 'iOS',
        available: PlatformCapabilities.isIOS,
      );
    case AppPermission.photoLibrary:
      return PermissionDescriptor(
        title: 'Photo Library',
        description: 'Protects sensitive photos in the encrypted vault.',
        platformHint: 'iOS, macOS',
        available: PlatformCapabilities.isIOS || PlatformCapabilities.isMacOS,
      );

    // ── macOS ──────────────────────────────────────────────────────────
    case AppPermission.macosAccessibility:
      return PermissionDescriptor(
        title: 'Accessibility',
        description: 'Required for AppLockX to detect foreground apps and enforce policies.',
        platformHint: 'macOS only',
        available: PlatformCapabilities.isMacOS,
      );
    case AppPermission.fullDiskAccess:
      return PermissionDescriptor(
        title: 'Full Disk Access',
        description: 'Required for file vault protection across all directories.',
        platformHint: 'macOS only',
        available: PlatformCapabilities.isMacOS,
      );
    case AppPermission.macosBiometrics:
      return PermissionDescriptor(
        title: 'Touch ID',
        description: 'Quick biometric unlock via Touch ID.',
        platformHint: 'macOS only',
        available: PlatformCapabilities.isMacOS,
      );
    case AppPermission.macosNotifications:
      return PermissionDescriptor(
        title: 'Notifications',
        description: 'Shows security alerts and enforcement status.',
        platformHint: 'macOS',
        available: PlatformCapabilities.isMacOS,
      );

    // ── Windows ────────────────────────────────────────────────────────
    case AppPermission.windowsHello:
      return PermissionDescriptor(
        title: 'Windows Hello',
        description: 'Biometric unlock via fingerprint, face recognition, or PIN.',
        platformHint: 'Windows only',
        available: PlatformCapabilities.isWindows,
      );
    case AppPermission.windowsNotifications:
      return PermissionDescriptor(
        title: 'Notifications',
        description: 'Shows security alerts and enforcement status.',
        platformHint: 'Windows',
        available: PlatformCapabilities.isWindows,
      );

    // ── Linux ──────────────────────────────────────────────────────────
    case AppPermission.linuxKeyring:
      return PermissionDescriptor(
        title: 'Keyring / Secret Service',
        description: 'Stores your encrypted PIN and security keys in the system keyring.',
        platformHint: 'Linux only',
        available: PlatformCapabilities.isLinux,
      );
    case AppPermission.linuxNotifications:
      return PermissionDescriptor(
        title: 'Notifications',
        description: 'Shows security alerts and enforcement status.',
        platformHint: 'Linux',
        available: PlatformCapabilities.isLinux,
      );

    // ── Web ────────────────────────────────────────────────────────────
    case AppPermission.webNotifications:
      return const PermissionDescriptor(
        title: 'Browser Notifications',
        description: 'Shows security alerts even when the tab is in the background.',
        platformHint: 'Web only',
        available: true,
      );
    case AppPermission.webStorage:
      return const PermissionDescriptor(
        title: 'Local Storage',
        description: 'Persists your settings and encrypted data across sessions.',
        platformHint: 'Web only',
        available: true,
      );
  }
}

/// Returns all permissions relevant to the current platform.
List<AppPermission> get platformPermissions =>
    AppPermission.values.where((p) => describePermission(p).available).toList();

/// Reads permission states from the native bridge.
class PermissionController extends StateNotifier<AsyncValue<PermissionStatus>> {
  final MethodChannelService _bridge;
  PermissionController(this._bridge) : super(const AsyncValue.loading()) {
    refresh();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final states = <AppPermission, PermissionGrantState>{};

      // ── Android ────────────────────────────────────────────────────
      if (PlatformCapabilities.hasAccessibilitySettings) {
        states[AppPermission.accessibilityService] =
            await _check(() => _bridge.isAccessibilityServiceEnabled());
      }
      if (PlatformCapabilities.hasNotificationListenerSettings) {
        states[AppPermission.notificationListener] =
            await _check(() => _bridge.isNotificationAccessGranted());
      }
      if (PlatformCapabilities.supportsDeviceOwnerMode) {
        states[AppPermission.deviceAdmin] =
            await _check(() => _bridge.isDeviceOwner());
      }
      if (PlatformCapabilities.hasUsageStatsSettings) {
        states[AppPermission.usageStats] =
            await _check(() => _bridge.isUsageStatsPermissionGranted());
      }
      if (PlatformCapabilities.isAndroid) {
        states[AppPermission.overlay] =
            await _check(() => _bridge.isOverlayPermissionGranted());
      }

      // ── iOS ────────────────────────────────────────────────────────
      if (PlatformCapabilities.isIOS) {
        states[AppPermission.faceId] =
            await _check(() => _bridge.isBiometricAvailable());
        states[AppPermission.screenTime] =
            await _check(() => _bridge.isDeviceOwner()); // repurposed
        states[AppPermission.iosNotifications] =
            await _check(() => _bridge.isNotificationAccessGranted());
        states[AppPermission.photoLibrary] =
            await _check(() => _bridge.isPhotoLibraryAccessGranted());
      }

      // ── macOS ──────────────────────────────────────────────────────
      if (PlatformCapabilities.isMacOS) {
        states[AppPermission.macosAccessibility] =
            await _check(() => _bridge.isAccessibilityServiceEnabled());
        states[AppPermission.fullDiskAccess] =
            await _check(() => _bridge.isFullDiskAccessGranted());
        states[AppPermission.macosBiometrics] =
            await _check(() => _bridge.isBiometricAvailable());
        states[AppPermission.macosNotifications] =
            await _check(() => _bridge.isNotificationAccessGranted());
      }

      // ── Windows ────────────────────────────────────────────────────
      if (PlatformCapabilities.isWindows) {
        states[AppPermission.windowsHello] =
            await _check(() => _bridge.isBiometricAvailable());
        states[AppPermission.windowsNotifications] =
            await _check(() => _bridge.isNotificationAccessGranted());
      }

      // ── Linux ──────────────────────────────────────────────────────
      if (PlatformCapabilities.isLinux) {
        states[AppPermission.linuxKeyring] =
            await _check(() => _bridge.isKeyringAvailable());
        states[AppPermission.linuxNotifications] =
            await _check(() => _bridge.isNotificationAccessGranted());
      }

      // ── Web ────────────────────────────────────────────────────────
      if (kIsWeb) {
        states[AppPermission.webNotifications] =
            await _check(() => _bridge.isWebNotificationGranted());
        states[AppPermission.webStorage] =
            PermissionGrantState.granted; // always available
      }

      state = AsyncValue.data(PermissionStatus(states));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<PermissionGrantState> _check(
      Future<bool> Function() check) async {
    try {
      return (await check())
          ? PermissionGrantState.granted
          : PermissionGrantState.denied;
    } catch (_) {
      return PermissionGrantState.unknown;
    }
  }

  // ── Request / open settings ─────────────────────────────────────────

  Future<void> request(AppPermission permission) async {
    switch (permission) {
      // Android
      case AppPermission.accessibilityService:
        await _bridge.openAccessibilitySettings();
      case AppPermission.notificationListener:
        await _bridge.openNotificationListenerSettings();
      case AppPermission.deviceAdmin:
        await _bridge.requestDeviceAdmin();
      case AppPermission.usageStats:
        await _bridge.openUsageStatsSettings();
      case AppPermission.overlay:
        await _bridge.openOverlaySettings();

      // iOS
      case AppPermission.faceId:
        await _bridge.requestBiometric();
      case AppPermission.screenTime:
        await _bridge.requestDeviceAdmin(); // repurposed
      case AppPermission.iosNotifications:
        await _bridge.requestIosNotificationPermission();
      case AppPermission.photoLibrary:
        await _bridge.requestPhotoLibraryPermission();

      // macOS
      case AppPermission.macosAccessibility:
        await _bridge.openAccessibilitySettings();
      case AppPermission.fullDiskAccess:
        await _bridge.openFullDiskAccessSettings();
      case AppPermission.macosBiometrics:
        await _bridge.requestBiometric();
      case AppPermission.macosNotifications:
        await _bridge.requestIosNotificationPermission(); // same UNUserNotificationCenter

      // Windows
      case AppPermission.windowsHello:
        await _bridge.requestBiometric();
      case AppPermission.windowsNotifications:
        await _bridge.requestWindowsNotificationPermission();

      // Linux
      case AppPermission.linuxKeyring:
        await _bridge.requestKeyringAccess();
      case AppPermission.linuxNotifications:
        await _bridge.requestLinuxNotificationPermission();

      // Web
      case AppPermission.webNotifications:
        await _bridge.requestWebNotificationPermission();
      case AppPermission.webStorage:
        break; // no action needed
    }
  }
}

final permissionControllerProvider =
    StateNotifierProvider<PermissionController, AsyncValue<PermissionStatus>>(
        (ref) {
  return PermissionController(ref.watch(methodChannelServiceProvider));
});
