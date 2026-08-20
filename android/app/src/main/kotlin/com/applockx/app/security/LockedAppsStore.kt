package com.applockx.app.security

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteException

/**
 * Reads the App Lock Engine's persisted lock state directly from the
 * SQLite database Flutter's `sqflite` plugin owns
 * (`core/database/app_database.dart`, table `locked_apps`).
 *
 * Deliberate architecture: `AppLockAccessibilityService` needs to answer
 * "is this app locked?" synchronously on every foreground-window-change
 * event, even when the Flutter engine isn't currently attached (the
 * accessibility service runs independently in the background). Rather
 * than duplicating lock state into a second native store that would need
 * to stay in sync, this opens the *same* database file read-only —
 * `sqflite` uses Android's standard SQLite implementation under the hood,
 * so the file is fully readable from native code with no special bridging.
 */
object LockedAppsStore {
    private const val DB_NAME = "applockx.db"

    fun isLocked(context: Context, packageName: String): Boolean {
        val dbFile = context.getDatabasePath(DB_NAME)
        if (!dbFile.exists()) return false

        var db: SQLiteDatabase? = null
        return try {
            db = SQLiteDatabase.openDatabase(dbFile.path, null, SQLiteDatabase.OPEN_READONLY)
            db.rawQuery(
                "SELECT is_locked FROM locked_apps WHERE package_name = ? LIMIT 1",
                arrayOf(packageName)
            ).use { cursor ->
                if (cursor.moveToFirst()) cursor.getInt(0) == 1 else false
            }
        } catch (e: SQLiteException) {
            // DB not yet created (first launch, before Flutter has opened it
            // once) or a transient lock — fail closed to "not locked" rather
            // than crash the accessibility service.
            false
        } finally {
            db?.close()
        }
    }
}
