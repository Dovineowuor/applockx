import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Single SQLite database backing every persisted feature module
/// (App Lock, Policy Engine, Notification Privacy, File Protection,
/// Activity Logging, Backup & Recovery, Anti-Theft events).
///
/// Credentials (PIN hash/salt, biometric/passkey flags) intentionally stay
/// in `SecureStorageService` — Keystore-backed secure storage, not this
/// database — per the whitepaper's security model. This database holds
/// structured, non-secret application state.
class AppDatabase {
  AppDatabase._internal();
  static final AppDatabase instance = AppDatabase._internal();

  static const int _schemaVersion = 2;
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'applockx.db');
    return openDatabase(
      path,
      version: _schemaVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE locked_apps (
        package_name TEXT PRIMARY KEY,
        display_name TEXT NOT NULL,
        is_locked INTEGER NOT NULL DEFAULT 0,
        lock_mode TEXT NOT NULL DEFAULT 'either',
        last_unlocked_at INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE security_policies (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        severity TEXT NOT NULL,
        enabled INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE notification_rules (
        package_name TEXT PRIMARY KEY,
        display_name TEXT NOT NULL,
        masking_enabled INTEGER NOT NULL DEFAULT 0,
        mode TEXT NOT NULL DEFAULT 'hideContent'
      )
    ''');

    batch.execute('''
      CREATE TABLE protected_files (
        id TEXT PRIMARY KEY,
        file_name TEXT NOT NULL,
        type TEXT NOT NULL,
        size_bytes INTEGER NOT NULL,
        added_at INTEGER NOT NULL,
        encrypted INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE activity_log (
        id TEXT PRIMARY KEY,
        timestamp INTEGER NOT NULL,
        category TEXT NOT NULL,
        severity TEXT NOT NULL,
        message TEXT NOT NULL
      )
    ''');
    batch.execute('CREATE INDEX idx_activity_log_timestamp ON activity_log(timestamp DESC)');
    batch.execute('CREATE INDEX idx_activity_log_category ON activity_log(category)');

    batch.execute('''
      CREATE TABLE backup_snapshots (
        id TEXT PRIMARY KEY,
        created_at INTEGER NOT NULL,
        scope TEXT NOT NULL,
        size_bytes INTEGER NOT NULL,
        encrypted INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE backup_data (
        id TEXT PRIMARY KEY,
        data TEXT NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE recovery_state (
        id INTEGER PRIMARY KEY CHECK (id = 0),
        status TEXT NOT NULL,
        initiated_at INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE anti_theft_events (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        timestamp INTEGER NOT NULL,
        risk_score REAL NOT NULL,
        description TEXT NOT NULL
      )
    ''');
    batch.execute('CREATE INDEX idx_anti_theft_timestamp ON anti_theft_events(timestamp DESC)');

    await batch.commit(noResult: true);
    await _seed(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS backup_data (
          id TEXT PRIMARY KEY,
          data TEXT NOT NULL
        )
      ''');
    }
  }

  /// First-run seed data so the app isn't an empty shell on install —
  /// every row created here is then a normal, mutable, persisted record;
  /// nothing is regenerated from these constants after this point.
  Future<void> _seed(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();

    for (final app in [
      {'package_name': 'com.whatsapp', 'display_name': 'WhatsApp', 'is_locked': 1},
      {'package_name': 'com.instagram.android', 'display_name': 'Instagram', 'is_locked': 1},
      {'package_name': 'com.google.android.gm', 'display_name': 'Gmail', 'is_locked': 0},
      {'package_name': 'com.android.settings', 'display_name': 'Settings', 'is_locked': 1},
      {'package_name': 'com.android.vending', 'display_name': 'Play Store', 'is_locked': 0},
      {
        'package_name': 'com.google.android.apps.photos',
        'display_name': 'Photos',
        'is_locked': 0,
      },
    ]) {
      batch.insert('locked_apps', {'lock_mode': 'either', 'last_unlocked_at': null, ...app});
    }

    for (final policy in [
      {
        'id': 'pol_uninstall_protect',
        'name': 'Uninstall Protection',
        'description': 'Prevents uninstalling AppLockX without authentication.',
        'severity': 'critical',
        'enabled': 1,
      },
      {
        'id': 'pol_notif_privacy',
        'name': 'Notification Content Masking',
        'description': 'Hides sensitive notification content on locked apps.',
        'severity': 'medium',
        'enabled': 1,
      },
      {
        'id': 'pol_screenshot_block',
        'name': 'Screenshot Blocking',
        'description': 'Blocks screenshots within locked app sessions.',
        'severity': 'medium',
        'enabled': 0,
      },
      {
        'id': 'pol_rate_limit',
        'name': 'Brute-Force Rate Limiting',
        'description': 'Applies exponential backoff after repeated failed unlock attempts.',
        'severity': 'high',
        'enabled': 1,
      },
      {
        'id': 'pol_tamper_detect',
        'name': 'Anti-Tamper Detection',
        'description':
            'Detects modification of AppLockX package signature or debug attach.',
        'severity': 'critical',
        'enabled': 1,
      },
    ]) {
      batch.insert('security_policies', policy);
    }

    for (final rule in [
      {
        'package_name': 'com.whatsapp',
        'display_name': 'WhatsApp',
        'masking_enabled': 1,
        'mode': 'hideContent',
      },
      {
        'package_name': 'com.instagram.android',
        'display_name': 'Instagram',
        'masking_enabled': 1,
        'mode': 'hideAll',
      },
      {
        'package_name': 'com.google.android.gm',
        'display_name': 'Gmail',
        'masking_enabled': 0,
        'mode': 'hideContent',
      },
      {
        'package_name': 'com.android.vending',
        'display_name': 'Play Store',
        'masking_enabled': 0,
        'mode': 'hideContent',
      },
    ]) {
      batch.insert('notification_rules', rule);
    }

    batch.insert('activity_log', {
      'id': 'log_seed_init',
      'timestamp': now,
      'category': 'system',
      'severity': 'info',
      'message': 'AppLockX installed and initialized.',
    });

    batch.insert('recovery_state', {'id': 0, 'status': 'none', 'initiated_at': null});

    const day = 86400000;
    const hour = 3600000;
    batch.insert('backup_snapshots', {
      'id': 'bkp_seed_1',
      'created_at': now - (5 * day),
      'scope': 'fullConfiguration',
      'size_bytes': 42000,
      'encrypted': 1,
    });
    batch.insert('backup_snapshots', {
      'id': 'bkp_seed_2',
      'created_at': now - (20 * day),
      'scope': 'policiesOnly',
      'size_bytes': 6000,
      'encrypted': 1,
    });

    batch.insert('anti_theft_events', {
      'id': 'evt_seed_1',
      'type': 'failedUnlockBurst',
      'timestamp': now - (12 * 60000),
      'risk_score': 0.55,
      'description': '5 consecutive failed PIN attempts detected.',
    });
    batch.insert('anti_theft_events', {
      'id': 'evt_seed_2',
      'type': 'accessibilityServiceDisabled',
      'timestamp': now - (3 * hour),
      'risk_score': 0.8,
      'description': 'AccessibilityService was disabled by the user.',
    });
    batch.insert('anti_theft_events', {
      'id': 'evt_seed_3',
      'type': 'unknownLocationUnlock',
      'timestamp': now - day,
      'risk_score': 0.3,
      'description': 'Successful unlock from a previously unseen network.',
    });

    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
      _db = null;
    }
  }
}
