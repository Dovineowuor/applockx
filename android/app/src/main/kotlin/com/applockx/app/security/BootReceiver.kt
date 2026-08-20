package com.applockx.app.security

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Persistence Engine entry point: re-establishes the enforcement service
 * and re-arms the App Lock Engine after device reboot, ensuring survival
 * across reboot and service interruptions.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            val serviceIntent = Intent(context, EnforcementForegroundService::class.java)
            context.startForegroundService(serviceIntent)
        }
    }
}
