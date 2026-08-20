import '../../../../core/database/app_database.dart';
import '../../../activity_logging/data/repositories/activity_log_repository_impl.dart';
import '../../../activity_logging/domain/entities/activity_log_entry.dart';
import '../../../activity_logging/domain/repositories/activity_log_repository.dart';
import '../../domain/entities/security_policy.dart';
import '../../domain/repositories/policy_repository.dart';

class PolicyRepositoryImpl implements PolicyRepository {
  final AppDatabase _db;
  final ActivityLogRepository _activityLog;
  PolicyRepositoryImpl({AppDatabase? db, ActivityLogRepository? activityLog})
      : _db = db ?? AppDatabase.instance,
        _activityLog = activityLog ?? ActivityLogRepositoryImpl();

  SecurityPolicy _fromRow(Map<String, Object?> row) {
    return SecurityPolicy(
      id: row['id'] as String,
      name: row['name'] as String,
      description: row['description'] as String,
      severity: PolicySeverity.values.firstWhere(
        (s) => s.name == row['severity'],
        orElse: () => PolicySeverity.info,
      ),
      enabled: (row['enabled'] as int) == 1,
    );
  }

  @override
  Future<List<SecurityPolicy>> getPolicies() async {
    final db = await _db.database;
    final rows = await db.query('security_policies', orderBy: 'name ASC');
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> setPolicyEnabled(String id, bool enabled) async {
    final db = await _db.database;
    await db.update(
      'security_policies',
      {'enabled': enabled ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );

    final rows = await db.query('security_policies', where: 'id = ?', whereArgs: [id], limit: 1);
    final name = rows.isNotEmpty ? rows.first['name'] as String : id;
    try {
      await _activityLog.append(ActivityLogEntry(
        id: generateLogId(),
        timestamp: DateTime.now(),
        category: ActivityLogCategory.policy,
        severity: ActivityLogSeverity.info,
        message: '${enabled ? "Enabled" : "Disabled"} "$name" policy.',
      ));
    } catch (_) {}
  }
}
