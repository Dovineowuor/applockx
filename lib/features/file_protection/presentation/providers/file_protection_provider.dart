import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../../data/repositories/file_protection_repository_impl.dart';
import '../../domain/entities/protected_file.dart';
import '../../domain/repositories/file_protection_repository.dart';

final fileProtectionRepositoryProvider =
    Provider<FileProtectionRepository>((ref) => FileProtectionRepositoryImpl(
          activityLog: ref.watch(activityLogRepositoryProvider),
          secureStorage: ref.watch(secureStorageServiceProvider),
        ));

class VaultUsage {
  final int used;
  final int capacity;
  const VaultUsage(this.used, this.capacity);
  double get ratio => capacity == 0 ? 0 : used / capacity;
}

final vaultUsageProvider = FutureProvider<VaultUsage>((ref) async {
  final repo = ref.watch(fileProtectionRepositoryProvider);
  final used = await repo.usedBytes;
  final capacity = await repo.vaultCapacityBytes;
  return VaultUsage(used, capacity);
});

class FileProtectionController extends StateNotifier<AsyncValue<List<ProtectedFile>>> {
  final FileProtectionRepository _repository;
  final Ref _ref;
  FileProtectionController(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(await _repository.getProtectedFiles());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
    _ref.invalidate(vaultUsageProvider);
  }

  Future<void> addMockFile(String fileName, ProtectedFileType type, int sizeBytes) async {
    await _repository.addFile(fileName, type, sizeBytes);
    await _load();
  }

  Future<void> remove(String id) async {
    await _repository.removeFile(id);
    await _load();
  }
}

final fileProtectionControllerProvider =
    StateNotifierProvider<FileProtectionController, AsyncValue<List<ProtectedFile>>>((ref) {
  return FileProtectionController(ref.watch(fileProtectionRepositoryProvider), ref);
});
