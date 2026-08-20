package com.applockx.app.security

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteException
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import com.applockx.app.MainActivity

/**
 * Notification Privacy module: intercepts notifications from locked apps
 * and masks sensitive content per the active policy set, addressing the
 * whitepaper's "notifications leak sensitive data" problem statement.
 *
 * Masked notifications are grouped under a summary notification so the
 * notification tray stays clean. Tapping a masked notification opens
 * AppLockX to let the user unlock the source app.
 */
class AppLockNotificationListenerService : NotificationListenerService() {

    companion object {
        private const val TAG = "NotifPrivacyService"
        private const val DB_NAME = "applockx.db"
        private const val MASKED_CHANNEL_ID = "applockx_masked_notifications"
        private const val SUMMARY_CHANNEL_ID = "applockx_notification_summary"
        private const val MASKED_NOTIFICATION_PREFIX = "applockx_masked_"
        private const val SUMMARY_NOTIFICATION_ID = 9999
    }

    private var maskedChannelCreated = false
    private var summaryChannelCreated = false

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return

        val packageName = sbn.packageName ?: return
        if (packageName == this.packageName) return // don't mask our own notifications

        val rule = queryNotificationRule(packageName) ?: return
        if (!rule.maskingEnabled) return

        cancelNotification(sbn.key)

        val maskedNotification = buildMaskedNotification(rule, sbn)
        notify(MASKED_NOTIFICATION_PREFIX + packageName, sbn.id, maskedNotification)
        updateSummaryNotification()
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        super.onNotificationRemoved(sbn)
        if (sbn == null) return
        cancelNotification(sbn.key)
        updateSummaryNotification()
    }

    // ── Masked notification ──────────────────────────────────────────

    private fun buildMaskedNotification(rule: NotificationRuleRaw, sbn: StatusBarNotification): Notification {
        ensureChannels()

        // Tap action: open AppLockX dashboard.
        val openIntent = Intent(this, MainActivity::class.java).apply {
            putExtra("open_dashboard", true)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val pendingOpen = PendingIntent.getActivity(
            this, sbn.id, openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val title = when (rule.mode) {
            "hideAll" -> rule.displayName
            "hideContent" -> sbn.notification.extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: rule.displayName
            else -> rule.displayName
        }
        val text = when (rule.mode) {
            "hideAll" -> "New notification"
            "hideContent" -> "Content hidden by AppLockX"
            else -> "New notification"
        }

        return Notification.Builder(this, MASKED_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(
                Notification.BigTextStyle()
                    .bigText(text)
                    .setSummaryText("AppLockX")
            )
            .setGroup(MASKED_NOTIFICATION_PREFIX + "group")
            .setContentIntent(pendingOpen)
            .setAutoCancel(true)
            .setColor(0xFF6C5CE7.toInt())
            .build()
    }

    // ── Summary notification ─────────────────────────────────────────

    private fun updateSummaryNotification() {
        ensureChannels()

        val maskedCount = activeNotifications?.count {
            it.key.startsWith(MASKED_NOTIFICATION_PREFIX)
        } ?: 0

        if (maskedCount == 0) {
            cancelNotification(SUMMARY_NOTIFICATION_ID.toString())
            return
        }

        val openIntent = Intent(this, MainActivity::class.java).apply {
            putExtra("open_dashboard", true)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val pendingOpen = PendingIntent.getActivity(
            this, 0, openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val summary = Notification.Builder(this, SUMMARY_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentTitle("AppLockX")
            .setContentText("$maskedCount notification${if (maskedCount > 1) "s" else ""} masked")
            .setGroup(MASKED_NOTIFICATION_PREFIX + "group")
            .setGroupSummary(true)
            .setContentIntent(pendingOpen)
            .setAutoCancel(false)
            .setColor(0xFF6C5CE7.toInt())
            .setStyle(
                Notification.InboxStyle()
                    .setBigContentTitle("AppLockX — Masked Notifications")
                    .setSummaryText("$maskedCount hidden")
            )
            .build()

        notify(SUMMARY_NOTIFICATION_ID.toString(), SUMMARY_NOTIFICATION_ID, summary)
    }

    // ── Channels ─────────────────────────────────────────────────────

    private fun ensureChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (!maskedChannelCreated) {
            val maskedChannel = NotificationChannel(
                MASKED_CHANNEL_ID,
                "Masked Notifications",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Notifications from locked apps with content hidden"
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(maskedChannel)
            maskedChannelCreated = true
        }

        if (!summaryChannelCreated) {
            val summaryChannel = NotificationChannel(
                SUMMARY_CHANNEL_ID,
                "Notification Summary",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Groups masked notifications into a single summary"
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(summaryChannel)
            summaryChannelCreated = true
        }
    }

    // ── DB query ─────────────────────────────────────────────────────

    private data class NotificationRuleRaw(
        val packageName: String,
        val displayName: String,
        val maskingEnabled: Boolean,
        val mode: String,
    )

    private fun queryNotificationRule(packageName: String): NotificationRuleRaw? {
        val dbFile = getDatabasePath(DB_NAME)
        if (!dbFile.exists()) return null

        var db: SQLiteDatabase? = null
        return try {
            db = SQLiteDatabase.openDatabase(dbFile.path, null, SQLiteDatabase.OPEN_READONLY)
            db.rawQuery(
                "SELECT display_name, masking_enabled, mode FROM notification_rules WHERE package_name = ? LIMIT 1",
                arrayOf(packageName)
            ).use { cursor ->
                if (cursor.moveToFirst()) {
                    NotificationRuleRaw(
                        packageName = packageName,
                        displayName = cursor.getString(0) ?: packageName,
                        maskingEnabled = cursor.getInt(1) == 1,
                        mode = cursor.getString(2) ?: "hideContent",
                    )
                } else null
            }
        } catch (e: SQLiteException) {
            Log.e(TAG, "Failed to query notification rules", e)
            null
        } finally {
            db?.close()
        }
    }
}
