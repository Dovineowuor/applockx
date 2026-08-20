import 'package:equatable/equatable.dart';

enum ActivityLogCategory {
  authentication,
  appLock,
  policy,
  antiTheft,
  dpc,
  fileProtection,
  system,
}

enum ActivityLogSeverity { info, warning, critical }

/// Immutable audit trail entry. Feeds the centralized policy evaluation
/// pipeline's observability surface — every security-relevant action across
/// modules is expected to append here.
class ActivityLogEntry extends Equatable {
  final String id;
  final DateTime timestamp;
  final ActivityLogCategory category;
  final ActivityLogSeverity severity;
  final String message;

  const ActivityLogEntry({
    required this.id,
    required this.timestamp,
    required this.category,
    required this.severity,
    required this.message,
  });

  @override
  List<Object?> get props => [id, timestamp, category, severity, message];
}
