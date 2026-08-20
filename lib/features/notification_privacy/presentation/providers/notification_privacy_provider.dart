import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../../data/repositories/notification_privacy_repository_impl.dart';
import '../../domain/entities/notification_rule.dart';
import '../../domain/repositories/notification_privacy_repository.dart';

final notificationPrivacyRepositoryProvider = Provider<NotificationPrivacyRepository>((ref) {
  return NotificationPrivacyRepositoryImpl(
    db: ref.watch(databaseProvider),
  );
});

final notificationAccessGrantedProvider = FutureProvider<bool>((ref) {
  return ref.watch(notificationPrivacyRepositoryProvider).isNotificationAccessGranted();
});

class NotificationPrivacyController extends StateNotifier<AsyncValue<List<NotificationRule>>> {
  final NotificationPrivacyRepository _repository;
  NotificationPrivacyController(this._repository) : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(await _repository.getRules());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> toggleMasking(String packageName, bool enabled) async {
    await _repository.setMaskingEnabled(packageName, enabled);
    await _load();
  }

  Future<void> setMode(String packageName, MaskingMode mode) async {
    await _repository.setMaskingMode(packageName, mode);
    await _load();
  }
}

final notificationPrivacyControllerProvider = StateNotifierProvider<
    NotificationPrivacyController, AsyncValue<List<NotificationRule>>>((ref) {
  return NotificationPrivacyController(ref.watch(notificationPrivacyRepositoryProvider));
});
