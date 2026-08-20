import '../entities/activity_log_entry.dart';

/// Activity Logging module contract — append-only, locally persisted audit
/// trail used for both the in-app log viewer and export for Backup & Recovery.
abstract class ActivityLogRepository {
  Future<List<ActivityLogEntry>> getEntries({ActivityLogCategory? category});
  Future<void> append(ActivityLogEntry entry);
  Future<void> clearAll();
}
