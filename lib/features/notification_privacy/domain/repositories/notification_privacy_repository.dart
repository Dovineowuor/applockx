import '../entities/notification_rule.dart';

/// Notification Privacy module contract — masks sensitive notification
/// content on locked/protected apps, addressing the whitepaper's
/// "notifications leak sensitive data" problem statement.
abstract class NotificationPrivacyRepository {
  Future<List<NotificationRule>> getRules();
  Future<void> setMaskingEnabled(String packageName, bool enabled);
  Future<void> setMaskingMode(String packageName, MaskingMode mode);
  Future<bool> isNotificationAccessGranted();
}
