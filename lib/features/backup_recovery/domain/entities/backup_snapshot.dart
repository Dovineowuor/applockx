import 'package:equatable/equatable.dart';

enum BackupScope { policiesOnly, fullConfiguration }

class BackupSnapshot extends Equatable {
  final String id;
  final DateTime createdAt;
  final BackupScope scope;
  final int sizeBytes;
  final bool encrypted;

  const BackupSnapshot({
    required this.id,
    required this.createdAt,
    required this.scope,
    required this.sizeBytes,
    this.encrypted = true,
  });

  @override
  List<Object?> get props => [id, createdAt, scope, sizeBytes, encrypted];
}

/// Cold-start recovery model state, per the whitepaper's Extended
/// Engineering Notes: activates after device reset or reinstallation,
/// requiring full identity re-verification before restoring access.
enum RecoveryStatus { none, identityPending, verified, restored }

class RecoveryState extends Equatable {
  final RecoveryStatus status;
  final DateTime? initiatedAt;

  const RecoveryState({this.status = RecoveryStatus.none, this.initiatedAt});

  RecoveryState copyWith({RecoveryStatus? status, DateTime? initiatedAt}) {
    return RecoveryState(
      status: status ?? this.status,
      initiatedAt: initiatedAt ?? this.initiatedAt,
    );
  }

  @override
  List<Object?> get props => [status, initiatedAt];
}
