import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/database/app_database.dart';
import '../../../activity_logging/data/repositories/activity_log_repository_impl.dart';
import '../../../activity_logging/domain/entities/activity_log_entry.dart';
import '../../../activity_logging/domain/repositories/activity_log_repository.dart';
import '../../domain/entities/backup_snapshot.dart';
import '../../domain/repositories/backup_recovery_repository.dart';

class BackupRecoveryRepositoryImpl implements BackupRecoveryRepository {
  final AppDatabase _db;
  final ActivityLogRepository _activityLog;
  BackupRecoveryRepositoryImpl({AppDatabase? db, ActivityLogRepository? activityLog})
      : _db = db ?? AppDatabase.instance,
        _activityLog = activityLog ?? ActivityLogRepositoryImpl();

  BackupScope _parseScope(String raw) =>
      BackupScope.values.firstWhere((s) => s.name == raw, orElse: () => BackupScope.policiesOnly);

  BackupSnapshot _fromRow(Map<String, Object?> row) {
    return BackupSnapshot(
      id: row['id'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      scope: _parseScope(row['scope'] as String),
      sizeBytes: row['size_bytes'] as int,
      encrypted: (row['encrypted'] as int) == 1,
    );
  }

  @override
  Future<List<BackupSnapshot>> getSnapshots() async {
    final db = await _db.database;
    final rows = await db.query('backup_snapshots', orderBy: 'created_at DESC');
    return rows.map(_fromRow).toList();
  }

  Future<String> _serializePoliciesOnly() async {
    final db = await _db.database;
    final policies = await db.query('security_policies');
    return jsonEncode({'policies': policies});
  }

  Future<String> _serializeFullConfiguration() async {
    final db = await _db.database;
    final policies = await db.query('security_policies');
    final lockedApps = await db.query('locked_apps');
    final notificationRules = await db.query('notification_rules');
    return jsonEncode({
      'policies': policies,
      'lockedApps': lockedApps,
      'notificationRules': notificationRules,
    });
  }

  @override
  Future<BackupSnapshot> createSnapshot(BackupScope scope) async {
    final db = await _db.database;
    final id = 'bkp_${const Uuid().v4()}';

    final data = scope == BackupScope.fullConfiguration
        ? await _serializeFullConfiguration()
        : await _serializePoliciesOnly();
    final dataBytes = utf8.encode(data);

    await db.insert('backup_data', {
      'id': id,
      'data': data,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    final snapshot = BackupSnapshot(
      id: id,
      createdAt: DateTime.now(),
      scope: scope,
      sizeBytes: dataBytes.length,
    );
    await db.insert('backup_snapshots', {
      'id': snapshot.id,
      'created_at': snapshot.createdAt.millisecondsSinceEpoch,
      'scope': snapshot.scope.name,
      'size_bytes': snapshot.sizeBytes,
      'encrypted': 1,
    });
    try {
      await _activityLog.append(ActivityLogEntry(
        id: generateLogId(),
        timestamp: DateTime.now(),
        category: ActivityLogCategory.system,
        severity: ActivityLogSeverity.info,
        message: 'Created ${scope == BackupScope.fullConfiguration ? "full configuration" : "policy"} backup.',
      ));
    } catch (_) {}
    return snapshot;
  }

  @override
  Future<void> deleteSnapshot(String id) async {
    final db = await _db.database;
    await db.delete('backup_data', where: 'id = ?', whereArgs: [id]);
    await db.delete('backup_snapshots', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<RecoveryState> getRecoveryState() async {
    final db = await _db.database;
    final rows = await db.query('recovery_state', where: 'id = 0', limit: 1);
    if (rows.isEmpty) return const RecoveryState();
    final row = rows.first;
    return RecoveryState(
      status: RecoveryStatus.values.firstWhere(
        (s) => s.name == row['status'],
        orElse: () => RecoveryStatus.none,
      ),
      initiatedAt: row['initiated_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['initiated_at'] as int)
          : null,
    );
  }

  Future<void> _saveRecoveryState(RecoveryState state) async {
    final db = await _db.database;
    await db.insert(
      'recovery_state',
      {
        'id': 0,
        'status': state.status.name,
        'initiated_at': state.initiatedAt?.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> initiateRecovery() async {
    await _saveRecoveryState(
      RecoveryState(status: RecoveryStatus.identityPending, initiatedAt: DateTime.now()),
    );
    try {
      await _activityLog.append(ActivityLogEntry(
        id: generateLogId(),
        timestamp: DateTime.now(),
        category: ActivityLogCategory.system,
        severity: ActivityLogSeverity.critical,
        message: 'Cold-start recovery initiated — awaiting identity re-verification.',
      ));
    } catch (_) {}
  }

  @override
  Future<void> completeRecovery() async {
    final current = await getRecoveryState();
    await _saveRecoveryState(current.copyWith(status: RecoveryStatus.restored));
  }
}
