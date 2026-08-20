import 'package:sqflite/sqflite.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/method_channel_service.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../activity_logging/data/repositories/activity_log_repository_impl.dart';
import '../../../activity_logging/domain/entities/activity_log_entry.dart';
import '../../../activity_logging/domain/repositories/activity_log_repository.dart';
import '../../domain/entities/locked_app.dart';
import '../../domain/repositories/app_lock_repository.dart';

/// Merges live installed-app data (from the native bridge, when available)
/// with persisted lock state from SQLite — the app list itself is dynamic
/// (whatever's on the device right now); which apps are locked, and in
/// what mode, is durable state that survives restarts.
class AppLockRepositoryImpl implements AppLockRepository {
  final MethodChannelService _bridge;
  final AppDatabase _db;
  final ActivityLogRepository _activityLog;
  AppLockRepositoryImpl({MethodChannelService? bridge, AppDatabase? db, ActivityLogRepository? activityLog})
      : _bridge = bridge ?? MethodChannelService.instance,
        _db = db ?? AppDatabase.instance,
        _activityLog = activityLog ?? ActivityLogRepositoryImpl();

  /// Used only when the native bridge is unavailable (e.g. running outside
  /// a real Android device/emulator) so the list isn't simply empty.
  static const List<Map<String, String>> _devFallbackPackages = [
    {'packageName': 'com.whatsapp', 'displayName': 'WhatsApp'},
    {'packageName': 'com.instagram.android', 'displayName': 'Instagram'},
    {'packageName': 'com.google.android.gm', 'displayName': 'Gmail'},
    {'packageName': 'com.android.settings', 'displayName': 'Settings'},
    {'packageName': 'com.android.vending', 'displayName': 'Play Store'},
    {'packageName': 'com.google.android.apps.photos', 'displayName': 'Photos'},
  ];

  String _labelFor(String packageName) {
    final parts = packageName.split('.');
    final last = parts.isNotEmpty ? parts.last : packageName;
    return last.isEmpty ? packageName : last[0].toUpperCase() + last.substring(1);
  }

  AppLockMode _parseMode(String raw) =>
      AppLockMode.values.firstWhere((m) => m.name == raw, orElse: () => AppLockMode.either);

  @override
  Future<List<LockedApp>> getInstalledApps() async {
    if (!PlatformCapabilities.supportsAppEnumeration) {
      // iOS structurally cannot enumerate other installed apps — this is
      // not a "bridge unavailable" case (the dev fallback list would be
      // misleading here, showing Android package names on iOS). Screens
      // should check PlatformCapabilities directly and show the Screen
      // Time explanation state instead of calling this at all.
      return const [];
    }

    final db = await _db.database;
    final rows = await db.query('locked_apps');
    final persisted = {for (final r in rows) r['package_name'] as String: r};

    List<Map<String, String>> devicePackages;
    try {
      final packages = await _bridge.getInstalledPackages();
      devicePackages = packages.map((p) => {'packageName': p, 'displayName': _labelFor(p)}).toList();
    } catch (_) {
      // Native bridge unavailable — fall back to a representative dev set
      // rather than returning an empty list.
      devicePackages = _devFallbackPackages;
    }

    return devicePackages.map((pkg) {
      final packageName = pkg['packageName']!;
      final row = persisted[packageName];
      return LockedApp(
        packageName: packageName,
        displayName: pkg['displayName']!,
        isLocked: row != null ? (row['is_locked'] as int) == 1 : false,
        mode: row != null ? _parseMode(row['lock_mode'] as String) : AppLockMode.either,
        lastUnlockedAt: row?['last_unlocked_at'] != null
            ? DateTime.fromMillisecondsSinceEpoch(row!['last_unlocked_at'] as int)
            : null,
      );
    }).toList();
  }

  @override
  Future<List<LockedApp>> getLockedApps() async =>
      (await getInstalledApps()).where((a) => a.isLocked).toList(growable: false);

  @override
  Future<void> setAppLocked(String packageName, bool locked) async {
    final db = await _db.database;
    final apps = await getInstalledApps();
    final app = apps.firstWhere(
      (a) => a.packageName == packageName,
      orElse: () => LockedApp(packageName: packageName, displayName: _labelFor(packageName)),
    );
    await db.insert(
      'locked_apps',
      {
        'package_name': packageName,
        'display_name': app.displayName,
        'is_locked': locked ? 1 : 0,
        'lock_mode': app.mode.name,
        'last_unlocked_at': app.lastUnlockedAt?.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    try {
      await _bridge.setAppRestriction(packageName, locked);
    } catch (_) {
      // Native bridge unavailable in dev — DB write above is still durable.
    }

    try {
      await _activityLog.append(ActivityLogEntry(
        id: generateLogId(),
        timestamp: DateTime.now(),
        category: ActivityLogCategory.appLock,
        severity: ActivityLogSeverity.info,
        message: '${locked ? "Locked" : "Unlocked"} ${app.displayName}.',
      ));
    } catch (_) {}
  }

  @override
  Future<void> setAppLockMode(String packageName, AppLockMode mode) async {
    final db = await _db.database;
    final apps = await getInstalledApps();
    final app = apps.firstWhere(
      (a) => a.packageName == packageName,
      orElse: () => LockedApp(packageName: packageName, displayName: _labelFor(packageName)),
    );
    await db.insert(
      'locked_apps',
      {
        'package_name': packageName,
        'display_name': app.displayName,
        'is_locked': app.isLocked ? 1 : 0,
        'lock_mode': mode.name,
        'last_unlocked_at': app.lastUnlockedAt?.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Stream<String> foregroundAppChanges() {
    try {
      return _bridge.foregroundAppStream.map((e) => e.toString());
    } catch (_) {
      return const Stream.empty();
    }
  }
}
