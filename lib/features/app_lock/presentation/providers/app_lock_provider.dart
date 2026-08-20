import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../../data/repositories/app_lock_repository_impl.dart';
import '../../domain/entities/locked_app.dart';
import '../../domain/repositories/app_lock_repository.dart';

final appLockRepositoryProvider =
    Provider<AppLockRepository>((ref) => AppLockRepositoryImpl(
          activityLog: ref.watch(activityLogRepositoryProvider),
        ));

class AppLockController extends StateNotifier<AsyncValue<List<LockedApp>>> {
  final AppLockRepository _repository;
  AppLockController(this._repository) : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    state = const AsyncValue.loading();
    try {
      final apps = await _repository.getInstalledApps();
      state = AsyncValue.data(apps);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Re-fetches from the repository. Exposed publicly so other screens
  /// (e.g. the Dashboard's pull-to-refresh) can force a resync without
  /// tearing down and recreating this controller.
  Future<void> refresh() => _load();

  Future<void> toggleLock(String packageName, bool locked) async {
    await _repository.setAppLocked(packageName, locked);
    await _load();
  }
}

final appLockControllerProvider =
    StateNotifierProvider<AppLockController, AsyncValue<List<LockedApp>>>((ref) {
  return AppLockController(ref.watch(appLockRepositoryProvider));
});

/// Single source of truth for "how many apps are locked" — derived from the
/// same controller the App Lock screen toggles, so the Dashboard count
/// updates immediately instead of drifting until a manual refresh.
final lockedAppsCountProvider = Provider<AsyncValue<int>>((ref) {
  final apps = ref.watch(appLockControllerProvider);
  return apps.whenData((list) => list.where((a) => a.isLocked).length);
});
