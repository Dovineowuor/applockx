import FlutterMacOS
import Foundation
import LocalAuthentication
import AppKit
import UserNotifications

/// macOS Native Security Bridge — handles permission checks and requests
/// specific to macOS. Mirrors the same MethodChannel interface as Android/iOS
/// so Dart-side MethodChannelService needs no platform branching.
class SecurityBridge: NSObject {

    static let channelName = "com.applockx.app/security_bridge"
    static let eventChannelName = "com.applockx.app/accessibility_events"

    static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger())
        let instance = SecurityBridge()
        channel.setMethodCallHandler(instance.handle)

        let eventChannel = FlutterEventChannel(name: eventChannelName, binaryMessenger: registrar.messenger())
        eventChannel.setStreamHandler(EmptyStreamHandler())
    }

    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        // ── Android-only (safe defaults on macOS) ─────────────────────
        case "isAccessibilityServiceEnabled":
            result(false) // macOS uses a different accessibility model

        case "isDeviceOwner":
            result(false)

        case "requestDeviceAdmin":
            result(false)

        case "setAppRestriction":
            result(FlutterError(
                code: "UNSUPPORTED_PLATFORM",
                message: "Per-app locking is not supported on macOS.",
                details: nil
            ))

        case "setUninstallProtection":
            result(nil)

        case "startForegroundEnforcementService":
            result(nil)

        case "getInstalledPackages":
            result([String]())

        case "isTamperDetected":
            result(false)

        case "isNotificationAccessGranted":
            checkNotificationPermission(result: result)

        case "isUsageStatsPermissionGranted":
            result(false)

        case "openAccessibilitySettings":
            openMacosAccessibilitySettings(result: result)

        case "openNotificationListenerSettings":
            openNotificationSettings(result: result)

        case "openUsageStatsSettings":
            result(nil)

        case "openOverlaySettings":
            result(nil)

        // ── macOS Accessibility ───────────────────────────────────────
        case "openMacosAccessibilitySettings":
            openMacosAccessibilitySettings(result: result)

        // ── macOS Full Disk Access ────────────────────────────────────
        case "isFullDiskAccessGranted":
            checkFullDiskAccess(result: result)

        case "openFullDiskAccessSettings":
            openFullDiskAccessSettings(result: result)

        // ── macOS Biometrics (Touch ID) ──────────────────────────────
        case "isBiometricAvailable":
            checkBiometricAvailable(result: result)

        case "requestBiometric":
            requestBiometricAuth(result: result)

        // ── macOS Notifications ───────────────────────────────────────
        case "isIosNotificationPermissionGranted":
            checkNotificationPermission(result: result)

        case "requestIosNotificationPermission":
            requestNotificationPermission(result: result)

        // ── macOS Photo Library ───────────────────────────────────────
        case "isPhotoLibraryAccessGranted":
            result(false) // macOS photo access requires different API

        case "requestPhotoLibraryPermission":
            result(false)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // ── Accessibility ──────────────────────────────────────────────────

    private func openMacosAccessibilitySettings(result: @escaping FlutterResult) {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
        result(nil)
    }

    // ── Full Disk Access ───────────────────────────────────────────────

    private func checkFullDiskAccess(result: @escaping FlutterResult) {
        // Test by trying to access a protected path
        let testPath = "/Library/Application Support/com.apple.TCC"
        let hasAccess = FileManager.default.isReadableFile(atPath: testPath)
        result(hasAccess)
    }

    private func openFullDiskAccessSettings(result: @escaping FlutterResult) {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!
        NSWorkspace.shared.open(url)
        result(nil)
    }

    // ── Biometric (Touch ID) ───────────────────────────────────────────

    private func checkBiometricAvailable(result: @escaping FlutterResult) {
        let context = LAContext()
        var error: NSError?
        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        result(canEvaluate && error == nil)
    }

    private func requestBiometricAuth(result: @escaping FlutterResult) {
        let context = LAContext()
        context.localizedCancelTitle = "Use Password"
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Unlock AppLockX") { success, error in
            DispatchQueue.main.async {
                result(success)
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

    private func openNotificationSettings(result: @escaping FlutterResult) {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications")!
        NSWorkspace.shared.open(url)
        result(nil)
    }
}

/// Empty stream handler for EventChannel where no native events exist.
class EmptyStreamHandler: NSObject, FlutterStreamHandler {
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        return nil
    }
}
