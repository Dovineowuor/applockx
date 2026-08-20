import 'package:equatable/equatable.dart';

enum MaskingMode {
  hideContent,     // Title kept, body replaced with placeholder
  hideAll,          // Entire notification replaced with generic "New notification"
  showTrusted,      // Content shown only when device is in a trusted session
}

/// Per-app notification privacy rule enforced by the native
/// AppLockNotificationListenerService before a notification is reposted.
class NotificationRule extends Equatable {
  final String packageName;
  final String displayName;
  final bool maskingEnabled;
  final MaskingMode mode;

  const NotificationRule({
    required this.packageName,
    required this.displayName,
    this.maskingEnabled = false,
    this.mode = MaskingMode.hideContent,
  });

  NotificationRule copyWith({bool? maskingEnabled, MaskingMode? mode}) {
    return NotificationRule(
      packageName: packageName,
      displayName: displayName,
      maskingEnabled: maskingEnabled ?? this.maskingEnabled,
      mode: mode ?? this.mode,
    );
  }

  @override
  List<Object?> get props => [packageName, displayName, maskingEnabled, mode];
}
