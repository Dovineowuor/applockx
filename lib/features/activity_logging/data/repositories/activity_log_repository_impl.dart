import 'package:uuid/uuid.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/activity_log_entry.dart';
import '../../domain/repositories/activity_log_repository.dart';

class ActivityLogRepositoryImpl implements ActivityLogRepository {
  final AppDatabase _db;
  ActivityLogRepositoryImpl({AppDatabase? db}) : _db = db ?? AppDatabase.instance;

  /// Rolling retention window — keeps the log from growing unbounded on an
  /// offline-first device with no remote archive.
  static const int _retentionLimit = 500;

  ActivityLogCategory _parseCategory(String raw) => ActivityLogCategory.values.firstWhere(
        (c) => c.name == raw,
        orElse: () => ActivityLogCategory.system,
      );

  ActivityLogSeverity _parseSeverity(String raw) => ActivityLogSeverity.values.firstWhere(
        (s) => s.name == raw,
        orElse: () => ActivityLogSeverity.info,
      );

  ActivityLogEntry _fromRow(Map<String, Object?> row) {
    return ActivityLogEntry(
      id: row['id'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(row['timestamp'] as int),
      category: _parseCategory(row['category'] as String),
      severity: _parseSeverity(row['severity'] as String),
      message: row['message'] as String,
    );
  }

  @override
  Future<List<ActivityLogEntry>> getEntries({ActivityLogCategory? category}) async {
    final db = await _db.database;
    final rows = await db.query(
      'activity_log',
      where: category != null ? 'category = ?' : null,
      whereArgs: category != null ? [category.name] : null,
      orderBy: 'timestamp DESC',
    );
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> append(ActivityLogEntry entry) async {
    final db = await _db.database;
    await db.insert('activity_log', {
      'id': entry.id,
      'timestamp': entry.timestamp.millisecondsSinceEpoch,
      'category': entry.category.name,
      'severity': entry.severity.name,
      'message': entry.message,
    });

    final countResult = await db.rawQuery('SELECT COUNT(*) as c FROM activity_log');
    final count = countResult.first['c'] as int;
    if (count > _retentionLimit) {
      await db.rawDelete('''
        DELETE FROM activity_log WHERE id IN (
          SELECT id FROM activity_log ORDER BY timestamp ASC LIMIT ?
        )
      ''', [count - _retentionLimit]);
    }
  }

  @override
  Future<void> clearAll() async {
    final db = await _db.database;
    await db.delete('activity_log');
  }
}

/// Convenience for other repositories to append a log entry without each
/// one needing to know the entity's exact shape.
String generateLogId() => 'log_${const Uuid().v4()}';
