import Flutter
import Foundation
import LocalAuthentication
import Photos
import UserNotifications

#if canImport(FamilyControls)
import FamilyControls
#endif

/// iOS Native Security Bridge — mirrors MainActivity.kt's MethodChannel
/// surface (`com.applockx.app/security_bridge`) so the Dart-side
/// `MethodChannelService` needs no platform branching. What each method
/// actually *does* differs sharply from Android, because iOS's sandboxing
/// model forbids most of what the Android bridge does:
///
///   - No foreground-app detection for other apps (no AccessibilityService
///     equivalent) — `isAccessibilityServiceEnabled` is always false.
///   - No installed-package enumeration — `getInstalledPackages` returns [].
///   - No reading another app's notifications — `isNotificationAccessGranted`
///     is always false.
///   - No uninstall-blocking API for a regular app — `setUninstallProtection`
///     is a no-op.
///   - `isDeviceOwner` / `requestDeviceAdmin` are repurposed to represent
///     Screen Time (FamilyControls) authorization, the closest iOS concept
///     to "elevated capability granted by the OS" — NOT MDM device
///     ownership, which has no consumer-app equivalent at all.
///
/// See `PlatformCapabilities` on the Dart side for the single source of
/// truth the UI uses to decide what to show on each platform.
class SecurityBridge: NSObject {

    static let channelName = "com.applockx.app/security_bridge"
    static let eventChannelName = "com.applockx.app/accessibility_events"

    static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger())
        let instance = SecurityBridge()
        channel.setMethodCallHandler(instance.handle)

        // No foreground-app detection is possible on iOS (see class doc),
        // so this stream simply never emits — registered anyway so a
        // listener gets a valid empty stream instead of a missing-plugin
        // error if one is ever added on the Dart side.
        let eventChannel = FlutterEventChannel(name: eventChannelName, binaryMessenger: registrar.messenger())
        eventChannel.setStreamHandler(EmptyStreamHandler())
    }

    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        // ── Android-only (always returns safe defaults on iOS) ────────
        case "isAccessibilityServiceEnabled":
            result(false)

        case "isDeviceOwner":
            isScreenTimeAuthorized(result: result)

        case "requestDeviceAdmin":
            requestScreenTimeAuthorization(result: result)

        case "setAppRestriction":
            result(FlutterError(
                code: "UNSUPPORTED_PLATFORM",
                message: "Per-app locking on iOS requires the Screen Time FamilyActivityPicker; arbitrary package-name-based restriction is not supported.",
                details: nil
            ))

        case "setUninstallProtection":
            result(FlutterError(
                code: "UNSUPPORTED_PLATFORM",
                message: "Uninstall protection has no iOS equivalent outside MDM enrollment.",
                details: nil
            ))

        case "startForegroundEnforcementService":
            result(nil)

        case "getInstalledPackages":
            result([String]())

        case "isTamperDetected":
            result(JailbreakDetector.isJailbroken())

        case "isNotificationAccessGranted":
            result(false)

        case "isUsageStatsPermissionGranted":
            result(false)

        case "openAccessibilitySettings":
            result(nil)

        case "openNotificationListenerSettings":
            result(nil)

        case "openUsageStatsSettings":
            result(nil)

        case "openOverlaySettings":
            result(nil)

        // ── iOS biometric (Face ID / Touch ID) ───────────────────────
        case "isBiometricAvailable":
            checkBiometricAvailable(result: result)

        case "requestBiometric":
            requestBiometricAuth(result: result)

        // ── iOS notifications ────────────────────────────────────────
        case "isIosNotificationPermissionGranted":
            checkNotificationPermission(result: result)

        case "requestIosNotificationPermission":
            requestNotificationPermission(result: result)

        // ── iOS photo library ────────────────────────────────────────
        case "isPhotoLibraryAccessGranted":
            checkPhotoLibraryAccess(result: result)

        case "requestPhotoLibraryPermission":
            requestPhotoLibraryAccess(result: result)

        // ── iOS Screen Time ──────────────────────────────────────────
        case "requestScreenTimePermission":
            requestScreenTimeAuthorization(result: result)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // ── Biometric ──────────────────────────────────────────────────────

    private func checkBiometricAvailable(result: @escaping FlutterResult) {
        let context = LAContext()
        var error: NSError?
        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        result(canEvaluate && error == nil)
    }

    private func requestBiometricAuth(result: @escaping FlutterResult) {
        let context = LAContext()
        context.localizedCancelTitle = "Use PIN"
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Unlock AppLockX") { success, error in
            DispatchQueue.main.async {
                if success {
                    result(true)
                } else {
                    // Biometric not enrolled or user cancelled — return false
                    result(false)
                }
            }
        }
    }

    // ── Notifications ──────────────────────────────────────────────────

    private func checkNotificationPermission(result: @escaping FlutterResult) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                result(settings.authorizationStatus == .authorized)
            }
        }
    }

    private func requestNotificationPermission(result: @escaping FlutterResult) {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                DispatchQueue.main.async {
                    result(granted)
                }
            }
    }

    // ── Photo Library ──────────────────────────────────────────────────

    private func checkPhotoLibraryAccess(result: @escaping FlutterResult) {
        let status = PHPhotoLibrary.authorizationStatus()
        result(status == .authorized || status == .limited)
    }

    private func requestPhotoLibraryAccess(result: @escaping FlutterResult) {
        PHPhotoLibrary.requestAuthorization { status in
            DispatchQueue.main.async {
                result(status == .authorized || status == .limited)
            }
        }
    }

    // ── Screen Time ────────────────────────────────────────────────────

    private func isScreenTimeAuthorized(result: @escaping FlutterResult) {
        #if canImport(FamilyControls)
        if #available(iOS 16.0, *) {
            let status = AuthorizationCenter.shared.authorizationStatus
            result(status == .approved)
        } else {
            result(false)
        }
        #else
        result(false)
        #endif
    }

    private func requestScreenTimeAuthorization(result: @escaping FlutterResult) {
        #if canImport(FamilyControls)
        if #available(iOS 16.0, *) {
            Task {
                do {
                    try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                    result(AuthorizationCenter.shared.authorizationStatus == .approved)
                } catch {
                    result(false)
                }
            }
        } else {
            result(false)
        }
        #else
        result(false)
        #endif
    }
}

/// Best-effort jailbreak detection — the closest iOS analogue to Android's
/// APK-signature-based anti-tamper check. Neither approach is airtight;
/// this checks for common jailbreak artifacts and sandbox-escape ability.
enum JailbreakDetector {    static func isJailbroken() -> Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        let suspiciousPaths = [
            "/Applications/Cydia.app",
            "/Library/MobileSubstrate/MobileSubstrate.dylib",
            "/bin/bash",
            "/usr/sbin/sshd",
            "/etc/apt",
            "/private/var/lib/apt",
        ]
        for path in suspiciousPaths where FileManager.default.fileExists(atPath: path) {
            return true
        }

        let testPath = "/private/applockx_jailbreak_test.txt"
        do {
            try "test".write(toFile: testPath, atomically: true, encoding: .utf8)
            try FileManager.default.removeItem(atPath: testPath)
            return true // successfully wrote outside the sandbox
        } catch {
            return false
        }
        #endif
    }
}

/// A stream handler that registers successfully but never emits — used
/// where no native events are structurally possible (see EventChannel
/// registration above), so Dart-side `.listen()` gets a valid empty
/// stream instead of a MissingPluginException.
class EmptyStreamHandler: NSObject, FlutterStreamHandler {
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        return nil
    }
}
