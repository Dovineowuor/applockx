package com.applockx.app.security

import android.content.Context
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.os.Build
import android.os.Debug
import java.security.MessageDigest

/**
 * Anti-Tamper Detection (Policy Engine rule `pol_tamper_detect`).
 *
 * Computes the SHA-256 hash of the app's signing certificate and compares
 * it against the known-good release signing hash. A mismatch means the
 * APK was re-signed (e.g. repackaged after patching) — the standard
 * signature-based tamper check on Android.
 */
object SignatureVerifier {

    /**
     * SHA-256 of the release keystore's signing certificate, hex-encoded.
     * Injected at build time via build.gradle's buildConfigField.
     * Falls back to empty string in debug builds (bypassing verification).
     */
    private val EXPECTED_SIGNATURE_SHA256: String by lazy {
        try {
            val clazz = Class.forName("com.applockx.app.BuildConfig")
            clazz.getField("EXPECTED_SIGNATURE_SHA256").get(null) as? String ?: ""
        } catch (_: Exception) {
            ""
        }
    }

    fun isTampered(context: Context): Boolean {
        // Debug builds are never considered tampered to avoid blocking development.
        if (isDebugBuild(context)) return false

        val expected = EXPECTED_SIGNATURE_SHA256
        if (expected.isBlank()) return false

        val actual = currentSignatureSha256(context) ?: return true
        return !actual.equals(expected, ignoreCase = true)
    }

    private fun isDebugBuild(context: Context): Boolean {
        return try {
            val pm = context.packageManager
            val appInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getApplicationInfo(context.packageName, PackageManager.ApplicationInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getApplicationInfo(context.packageName, 0)
            }
            (appInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0
        } catch (_: Exception) {
            false
        }
    }

    private fun currentSignatureSha256(context: Context): String? {
        return try {
            val pm = context.packageManager
            val signatures: Array<Signature> = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val info = pm.getPackageInfo(context.packageName, PackageManager.GET_SIGNING_CERTIFICATES)
                info.signingInfo?.apkContentsSigners ?: return null
            } else {
                @Suppress("DEPRECATION")
                val info = pm.getPackageInfo(context.packageName, PackageManager.GET_SIGNATURES)
                @Suppress("DEPRECATION")
                info.signatures ?: return null
            }
            if (signatures.isEmpty()) return null

            val digest = MessageDigest.getInstance("SHA-256")
            digest.update(signatures[0].toByteArray())
            digest.digest().joinToString("") { "%02x".format(it) }
        } catch (e: Exception) {
            null
        }
    }
}
