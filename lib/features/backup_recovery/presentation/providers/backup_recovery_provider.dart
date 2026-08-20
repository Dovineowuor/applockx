import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../../data/repositories/backup_recovery_repository_impl.dart';
import '../../domain/entities/backup_snapshot.dart';
import '../../domain/repositories/backup_recovery_repository.dart';

final backupRecoveryRepositoryProvider =
    Provider<BackupRecoveryRepository>((ref) => BackupRecoveryRepositoryImpl(
          activityLog: ref.watch(activityLogRepositoryProvider),
        ));

final recoveryStateProvider = FutureProvider<RecoveryState>((ref) {
  return ref.watch(backupRecoveryRepositoryProvider).getRecoveryState();
});

class BackupController extends StateNotifier<AsyncValue<List<BackupSnapshot>>> {
  final BackupRecoveryRepository _repository;
  BackupController(this._repository) : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(await _repository.getSnapshots());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createSnapshot(BackupScope scope) async {
    await _repository.createSnapshot(scope);
    await _load();
  }

  Future<void> deleteSnapshot(String id) async {
    await _repository.deleteSnapshot(id);
    await _load();
  }
}

final backupControllerProvider =
    StateNotifierProvider<BackupController, AsyncValue<List<BackupSnapshot>>>((ref) {
  return BackupController(ref.watch(backupRecoveryRepositoryProvider));
});
