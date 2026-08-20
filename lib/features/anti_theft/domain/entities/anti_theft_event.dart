import 'package:equatable/equatable.dart';

enum AntiTheftEventType {
  failedUnlockBurst,
  simChanged,
  unknownLocationUnlock,
  debuggerAttached,
  signatureMismatch,
  accessibilityServiceDisabled,
}

class AntiTheftEvent extends Equatable {
  final String id;
  final AntiTheftEventType type;
  final DateTime timestamp;
  final double riskScore; // 0.0 (benign) - 1.0 (critical)
  final String description;

  const AntiTheftEvent({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.riskScore,
    required this.description,
  });

  @override
  List<Object?> get props => [id, type, timestamp, riskScore, description];
}
