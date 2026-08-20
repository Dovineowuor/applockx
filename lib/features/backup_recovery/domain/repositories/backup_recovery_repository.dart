import '../entities/backup_snapshot.dart';

/// Backup & Recovery module contract. Backups cover policy sets and
/// (optionally) full configuration — never raw credentials or vault
/// contents, which stay device-bound per the zero-trust security model.
abstract class BackupRecoveryRepository {
  Future<List<BackupSnapshot>> getSnapshots();
  Future<BackupSnapshot> createSnapshot(BackupScope scope);
  Future<void> deleteSnapshot(String id);
  Future<RecoveryState> getRecoveryState();
  Future<void> initiateRecovery();
  Future<void> completeRecovery();
}
