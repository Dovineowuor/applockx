package com.applockx.app.security

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import com.applockx.app.MainActivity
import io.flutter.plugin.common.EventChannel

/**
 * App Lock Engine sensor + trigger: observes window state changes to
 * detect the current foreground application, forwards changes to Flutter
 * via the accessibility EventChannel, and — the actual enforcement step —
 * brings AppLockX to the foreground whenever a locked app is opened, so
 * the existing zero-trust unlock gate blocks access to it.
 */
class AppLockAccessibilityService : AccessibilityService() {

    companion object {
        var eventSink: EventChannel.EventSink? = null

        // Debounces re-triggering the lock challenge for the same package
        // (window-state-changed events can fire several times in quick
        // succession for a single app switch).
        private var lastLockedTrigger: Pair<String, Long>? = null
        private const val RETRIGGER_COOLDOWN_MS = 2000L

        fun isEnabled(context: Context): Boolean {
            val enabledServices = Settings.Secure.getString(
                context.contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            ) ?: return false
            return enabledServices.contains(context.packageName)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val eventPackageName = event.packageName?.toString() ?: return

        eventSink?.success(
            mapOf(
                "packageName" to eventPackageName,
                "timestamp" to System.currentTimeMillis()
            )
        )

        if (eventPackageName == packageName) return // don't challenge ourselves

        if (LockedAppsStore.isLocked(this, eventPackageName)) {
            val now = System.currentTimeMillis()
            val last = lastLockedTrigger
            if (last != null && last.first == eventPackageName && now - last.second < RETRIGGER_COOLDOWN_MS) {
                return // already mid-challenge for this app
            }
            lastLockedTrigger = eventPackageName to now

            // Bring AppLockX to the foreground so the Flutter-side zero-trust
            // redirect (GoRouter forces /unlock when untrusted) blocks access.
            // NOTE: this briefly shows the target app before AppLockX takes
            // over. A hardened build should add a SYSTEM_ALERT_WINDOW overlay
            // here to cover the screen instantly instead of relying on
            // activity-switch timing.
            val lockIntent = Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra("locked_package", eventPackageName)
            }
            startActivity(lockIntent)
        }
    }

    override fun onInterrupt() {}
}
