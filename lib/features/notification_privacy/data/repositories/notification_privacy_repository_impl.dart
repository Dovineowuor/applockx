import '../../../../core/database/app_database.dart';
import '../../../../core/network/method_channel_service.dart';
import '../../domain/entities/notification_rule.dart';
import '../../domain/repositories/notification_privacy_repository.dart';

class NotificationPrivacyRepositoryImpl implements NotificationPrivacyRepository {
  final MethodChannelService _bridge;
  final AppDatabase _db;
  NotificationPrivacyRepositoryImpl({MethodChannelService? bridge, AppDatabase? db})
      : _bridge = bridge ?? MethodChannelService.instance,
        _db = db ?? AppDatabase.instance;

  MaskingMode _parseMode(String raw) =>
      MaskingMode.values.firstWhere((m) => m.name == raw, orElse: () => MaskingMode.hideContent);

  NotificationRule _fromRow(Map<String, Object?> row) {
    return NotificationRule(
      packageName: row['package_name'] as String,
      displayName: row['display_name'] as String,
      maskingEnabled: (row['masking_enabled'] as int) == 1,
      mode: _parseMode(row['mode'] as String),
    );
  }

  @override
  Future<List<NotificationRule>> getRules() async {
    final db = await _db.database;
    final rows = await db.query('notification_rules', orderBy: 'display_name ASC');
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> setMaskingEnabled(String packageName, bool enabled) async {
    final db = await _db.database;
    await db.update(
      'notification_rules',
      {'masking_enabled': enabled ? 1 : 0},
      where: 'package_name = ?',
      whereArgs: [packageName],
    );
    // TODO: push updated rule set to AppLockNotificationListenerService via
    // the security bridge once a dedicated method is added natively.
  }

  @override
  Future<void> setMaskingMode(String packageName, MaskingMode mode) async {
    final db = await _db.database;
    await db.update(
      'notification_rules',
      {'mode': mode.name},
      where: 'package_name = ?',
      whereArgs: [packageName],
    );
  }

  @override
  Future<bool> isNotificationAccessGranted() async {
    try {
      return await _bridge.isNotificationAccessGranted();
    } catch (_) {
      return false;
    }
  }
}
