import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/method_channel_service.dart';
import '../../../../core/providers.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../activity_logging/data/repositories/activity_log_repository_impl.dart';
import '../../../activity_logging/domain/entities/activity_log_entry.dart';
import '../../../activity_logging/domain/repositories/activity_log_repository.dart';
import '../../domain/entities/device_policy_state.dart';

class DpcController extends StateNotifier<AsyncValue<DevicePolicyState>> {
  final MethodChannelService _bridge;
  final SecureStorageService _storage;
  final ActivityLogRepository _activityLog;

  DpcController(this._bridge, this._storage, this._activityLog)
      : super(const AsyncValue.loading()) {
    refresh();
  }

  Future<void> refresh() async {
    try {
      bool isOwner = false;
      try {
        isOwner = await _bridge.isDeviceOwner();
      } catch (_) {
        // Native bridge unavailable in scaffold/dev environment.
      }
      final persistedProtection =
          await _storage.read(AppConstants.keyUninstallProtectionEnabled);
      state = AsyncValue.data(DevicePolicyState(
        isDeviceOwner: isOwner,
        uninstallProtectionEnabled: persistedProtection == 'true',
      ));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> requestProvisioning() async {
    try {
      final granted = await _bridge.requestDeviceAdmin();
      final current = state.value ?? const DevicePolicyState();
      state = AsyncValue.data(current.copyWith(isDeviceOwner: granted));
      try {
        await _activityLog.append(ActivityLogEntry(
          id: generateLogId(),
          timestamp: DateTime.now(),
          category: ActivityLogCategory.dpc,
          severity: ActivityLogSeverity.critical,
          message: 'Device Owner provisioning requested.',
        ));
      } catch (_) {}
    } catch (_) {
      // Surface as no-op in dev mode; native module owns real provisioning flow.
    }
  }

  Future<void> toggleUninstallProtection(bool enabled) async {
    try {
      await _bridge.setUninstallProtection(enabled);
    } catch (_) {}
    await _storage.write(AppConstants.keyUninstallProtectionEnabled, enabled.toString());
    final current = state.value ?? const DevicePolicyState();
    state = AsyncValue.data(current.copyWith(uninstallProtectionEnabled: enabled));
    try {
      await _activityLog.append(ActivityLogEntry(
        id: generateLogId(),
        timestamp: DateTime.now(),
        category: ActivityLogCategory.dpc,
        severity: ActivityLogSeverity.info,
        message: 'Uninstall protection ${enabled ? "enabled" : "disabled"}.',
      ));
    } catch (_) {}
  }
}

final dpcControllerProvider =
    StateNotifierProvider<DpcController, AsyncValue<DevicePolicyState>>((ref) {
  return DpcController(
    ref.watch(methodChannelServiceProvider),
    ref.watch(secureStorageServiceProvider),
    ref.watch(activityLogRepositoryProvider),
  );
});
