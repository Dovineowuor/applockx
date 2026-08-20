package com.applockx.app.security

import android.app.admin.DeviceAdminReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences

/**
 * Device Policy Controller (DPC) admin receiver. Handles Device Owner /
 * Device Admin lifecycle callbacks used for uninstall prevention, app
 * restriction, and enterprise provisioning per the whitepaper's DPC section.
 *
 * Persists admin state to SharedPreferences so the Dart DPC provider can
 * read it on refresh without requiring the Flutter engine to be running.
 */
class AppLockDeviceAdminReceiver : DeviceAdminReceiver() {

    companion object {
        private const val PREFS_NAME = "applockx_dpc"
        private const val KEY_ADMIN_ACTIVE = "device_admin_active"

        /** Check persisted admin state (safe to call from any process). */
        fun isPersistedAdminActive(context: Context): Boolean {
            return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_ADMIN_ACTIVE, false)
        }
    }

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    override fun onEnabled(context: Context, intent: Intent) {
        super.onEnabled(context, intent)
        prefs(context).edit().putBoolean(KEY_ADMIN_ACTIVE, true).apply()
    }

    override fun onDisabled(context: Context, intent: Intent) {
        super.onDisabled(context, intent)
        prefs(context).edit().putBoolean(KEY_ADMIN_ACTIVE, false).apply()
    }
}
