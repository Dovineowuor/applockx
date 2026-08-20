import '../entities/security_policy.dart';

abstract class PolicyRepository {
  Future<List<SecurityPolicy>> getPolicies();
  Future<void> setPolicyEnabled(String id, bool enabled);
}
