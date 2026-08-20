import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../../domain/entities/activity_log_entry.dart';
import '../../domain/repositories/activity_log_repository.dart';

final selectedLogCategoryProvider = StateProvider<ActivityLogCategory?>((ref) => null);

class ActivityLogController extends StateNotifier<AsyncValue<List<ActivityLogEntry>>> {
  final ActivityLogRepository _repository;
  final Ref _ref;
  ActivityLogController(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    state = const AsyncValue.loading();
    try {
      final category = _ref.read(selectedLogCategoryProvider);
      state = AsyncValue.data(await _repository.getEntries(category: category));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() => _load();

  Future<void> clearAll() async {
    await _repository.clearAll();
    await _load();
  }

  Future<void> filterBy(ActivityLogCategory? category) async {
    _ref.read(selectedLogCategoryProvider.notifier).state = category;
    await _load();
  }
}

final activityLogControllerProvider =
    StateNotifierProvider<ActivityLogController, AsyncValue<List<ActivityLogEntry>>>((ref) {
  return ActivityLogController(ref.watch(activityLogRepositoryProvider), ref);
});
