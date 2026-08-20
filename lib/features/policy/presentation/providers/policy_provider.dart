import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../../data/repositories/policy_repository_impl.dart';
import '../../domain/entities/security_policy.dart';
import '../../domain/repositories/policy_repository.dart';

final policyRepositoryProvider = Provider<PolicyRepository>((ref) => PolicyRepositoryImpl(
      activityLog: ref.watch(activityLogRepositoryProvider),
    ));

class PolicyController extends StateNotifier<AsyncValue<List<SecurityPolicy>>> {
  final PolicyRepository _repository;
  PolicyController(this._repository) : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(await _repository.getPolicies());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> toggle(String id, bool enabled) async {
    await _repository.setPolicyEnabled(id, enabled);
    await _load();
  }
}

final policyControllerProvider =
    StateNotifierProvider<PolicyController, AsyncValue<List<SecurityPolicy>>>((ref) {
  return PolicyController(ref.watch(policyRepositoryProvider));
});
