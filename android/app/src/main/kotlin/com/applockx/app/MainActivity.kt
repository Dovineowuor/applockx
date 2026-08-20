package com.applockx.app

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import com.applockx.app.security.AppLockAccessibilityService
import com.applockx.app.security.AppLockDeviceAdminReceiver
import com.applockx.app.security.EnforcementForegroundService
import com.applockx.app.security.SignatureVerifier

/**
 * Entry point + Native Android Security Bridge host.
 *
 * Flutter is strictly the orchestration layer: this activity registers the
 * MethodChannel/EventChannel pair and forwards calls into native services
 * (DevicePolicyManager, AccessibilityService, foreground enforcement).
 * All enforcement logic lives in the native services themselves.
 */
class MainActivity : FlutterActivity() {

    private val bridgeChannel = "com.applockx.app/security_bridge"
    private val accessibilityEventChannel = "com.applockx.app/accessibility_events"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Check if opened from notification tap.
        handleIntent(intent)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, bridgeChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    // ── Status checks ─────────────────────────────────

                    "isAccessibilityServiceEnabled" ->
                        result.success(AppLockAccessibilityService.isEnabled(this))

                    "isNotificationAccessGranted" -> {
                        val enabledListeners = Settings.Secure.getString(
                            contentResolver, "enabled_notification_listeners"
                        ) ?: ""
                        result.success(enabledListeners.contains(packageName))
                    }

                    "isDeviceOwner" -> {
                        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                        result.success(dpm.isDeviceOwnerApp(packageName))
                    }

                    "isTamperDetected" ->
                        result.success(SignatureVerifier.isTampered(this))

                    "isUsageStatsPermissionGranted" -> {
                        val appOps = getSystemService(Context.APP_OPS_SERVICE) as android.app.AppOpsManager
                        val mode = appOps.unsafeCheckOpNoThrow(
                            android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                            android.os.Process.myUid(),
                            packageName
                        )
                        result.success(mode == android.app.AppOpsManager.MODE_ALLOWED)
                    }

                    "isOverlayPermissionGranted" -> {
                        result.success(android.provider.Settings.canDrawOverlays(this))
                    }

                    // ── Permission request actions ─────────────────────

                    "requestDeviceAdmin" -> {
                        val adminComponent = ComponentName(this, AppLockDeviceAdminReceiver::class.java)
                        val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                            putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, adminComponent)
                            putExtra(
                                DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                                "AppLockX requires device admin rights to enforce security policies."
                            )
                        }
                        startActivity(intent)
                        result.success(true)
                    }

                    "openAccessibilitySettings" -> {
                        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(null)
                    }

                    "openNotificationListenerSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(null)
                    }

                    "openUsageStatsSettings" -> {
                        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(null)
                    }

                    "openOverlaySettings" -> {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            android.net.Uri.parse("package:$packageName")
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(null)
                    }

                    // ── Enforcement actions ────────────────────────────

                    "setAppRestriction" -> {
                        val targetPackage = call.argument<String>("packageName")
                        val restricted = call.argument<Boolean>("restricted") ?: false
                        if (targetPackage != null) {
                            val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                            val adminComponent = ComponentName(this, AppLockDeviceAdminReceiver::class.java)
                            if (dpm.isDeviceOwnerApp(packageName)) {
                                try {
                                    dpm.setPackagesSuspended(adminComponent, arrayOf(targetPackage), restricted)
                                } catch (_: Exception) {
                                    // Non-fatal — the accessibility-service-based lock still applies.
                                }
                            }
                        }
                        result.success(null)
                    }

                    "setUninstallProtection" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                        val adminComponent = ComponentName(this, AppLockDeviceAdminReceiver::class.java)
                        if (dpm.isDeviceOwnerApp(packageName) || dpm.isAdminActive(adminComponent)) {
                            try {
                                dpm.setUninstallBlocked(adminComponent, packageName, enabled)
                                result.success(null)
                            } catch (e: SecurityException) {
                                result.error("UNINSTALL_PROTECTION_FAILED", e.message, null)
                            }
                        } else {
                            result.error(
                                "NOT_DEVICE_ADMIN",
                                "Device admin not active; cannot set uninstall protection.",
                                null
                            )
                        }
                    }

                    "startForegroundEnforcementService" -> {
                        val lockedCount = call.argument<Int>("locked_count") ?: 0
                        val riskScore = call.argument<Double>("risk_score")?.toFloat() ?: 0f
                        val intent = Intent(this, EnforcementForegroundService::class.java).apply {
                            putExtra("locked_count", lockedCount)
                            putExtra("risk_score", riskScore)
                        }
                        startForegroundService(intent)
                        result.success(null)
                    }

                    "getInstalledPackages" -> {
                        val packages = packageManager.getInstalledApplications(0)
                            .map { it.packageName }
                        result.success(packages)
                    }

                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, accessibilityEventChannel)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    AppLockAccessibilityService.eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    AppLockAccessibilityService.eventSink = null
                }
            })
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent) {
        if (intent.getBooleanExtra("open_dashboard", false)) {
            // Flutter router will handle the redirect via deep link.
            // The intent extra is read by the Dart side via a method channel.
            intent.removeExtra("open_dashboard")
        }
    }
}
