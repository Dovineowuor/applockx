package com.applockx.app.security

import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import com.applockx.app.MainActivity

/**
 * Security Core Engine's always-on presence: runtime enforcement, session
 * management heartbeat, and anti-tamper checks run from this foreground
 * service so policy evaluation survives app-switching and low-memory kills.
 *
 * The persistent notification serves double duty: keeps the service alive
 * AND surfaces security status in the notification tray / status bar.
 */
class EnforcementForegroundService : Service() {

    companion object {
        private const val TAG = "EnforcementService"
        const val CHANNEL_ID = "applockx_enforcement_channel"
        private const val HEARTBEAT_INTERVAL_MS = 60_000L
        private const val NOTIFICATION_ID = 1
        const val ACTION_TAMPER_DETECTED = "com.applockx.app.TAMPER_DETECTED"

        /** Broadcast action: tapped the foreground notification to open dashboard. */
        const val ACTION_OPEN_DASHBOARD = "com.applockx.app.OPEN_DASHBOARD"

        /** Number of locked apps (updated from Dart side). */
        var lockedAppsCount: Int = 0

        /** Risk score (0.0 - 1.0, updated from Dart side). */
        var riskScore: Float = 0f
    }

    private var handler: Handler? = null
    private var heartbeatThread: HandlerThread? = null

    private val heartbeatRunnable = object : Runnable {
        override fun run() {
            performHeartbeat()
            updateNotification()
            handler?.postDelayed(this, HEARTBEAT_INTERVAL_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannels()
        heartbeatThread = HandlerThread("EnforcementHeartbeat").apply { start() }
        handler = Handler(heartbeatThread!!.looper)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_OPEN_DASHBOARD -> {
                val openIntent = Intent(this, MainActivity::class.java).apply {
                    putExtra("open_dashboard", true)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                }
                startActivity(openIntent)
                return START_STICKY
            }
        }

        // Update static state from intent extras.
        lockedAppsCount = intent?.getIntExtra("locked_count", lockedAppsCount) ?: lockedAppsCount
        riskScore = intent?.getFloatExtra("risk_score", riskScore) ?: riskScore

        val notification = buildEnforcementNotification()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        handler?.removeCallbacks(heartbeatRunnable)
        handler?.postDelayed(heartbeatRunnable, HEARTBEAT_INTERVAL_MS)

        return START_STICKY
    }

    private fun performHeartbeat() {
        try {
            if (SignatureVerifier.isTampered(this)) {
                Log.w(TAG, "Tamper detected — broadcasting")
                val tamperIntent = Intent(ACTION_TAMPER_DETECTED).apply {
                    setPackage(packageName)
                }
                sendBroadcast(tamperIntent)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Heartbeat check failed", e)
        }
    }

    // ── Notification building ────────────────────────────────────────

    private fun buildEnforcementNotification(): Notification {
        val openIntent = Intent(this, EnforcementForegroundService::class.java).apply {
            action = ACTION_OPEN_DASHBOARD
        }
        val pendingOpen = PendingIntent.getService(
            this, 0, openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val riskLabel = when {
            riskScore >= 0.7f -> "Critical"
            riskScore >= 0.4f -> "Elevated"
            else -> "Normal"
        }

        val contentText = buildString {
            append("Enforcement active")
            if (lockedAppsCount > 0) append(" · $lockedAppsCount locked")
            append(" · Risk: $riskLabel")
        }

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentTitle("AppLockX")
            .setContentText(contentText)
            .setOngoing(true)
            .setSilent(true)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .setContentIntent(pendingOpen)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSubText("Security Active")
            .setColor(0xFF6C5CE7.toInt())
            .build()
    }

    private fun updateNotification() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(NOTIFICATION_ID, buildEnforcementNotification())
    }

    // ── Notification channels ────────────────────────────────────────

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        // Enforcement channel — persistent, low priority, no sound/vibration.
        val enforcementChannel = NotificationChannel(
            CHANNEL_ID,
            "Security Enforcement",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Persistent notification while AppLockX security enforcement is active"
            setShowBadge(false)
            enableVibration(false)
            setSound(null, null)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        manager.createNotificationChannel(enforcementChannel)
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        handler?.removeCallbacks(heartbeatRunnable)
        heartbeatThread?.quitSafely()
        heartbeatThread = null
        handler = null
        super.onDestroy()
    }
}
