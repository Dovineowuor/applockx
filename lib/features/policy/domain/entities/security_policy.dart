import 'package:equatable/equatable.dart';

enum PolicySeverity { info, low, medium, high, critical }

/// Structured app-level security rule, per the Policy Engine module.
class SecurityPolicy extends Equatable {
  final String id;
  final String name;
  final String description;
  final bool enabled;
  final PolicySeverity severity;
  final Map<String, dynamic> rule; // structured rule payload evaluated natively

  const SecurityPolicy({
    required this.id,
    required this.name,
    required this.description,
    required this.severity,
    this.enabled = true,
    this.rule = const {},
  });

  SecurityPolicy copyWith({bool? enabled}) => SecurityPolicy(
        id: id,
        name: name,
        description: description,
        severity: severity,
        enabled: enabled ?? this.enabled,
        rule: rule,
      );

  @override
  List<Object?> get props => [id, name, description, enabled, severity, rule];
}
