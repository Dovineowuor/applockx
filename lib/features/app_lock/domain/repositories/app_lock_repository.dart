import '../entities/locked_app.dart';

/// App Lock Engine contract: detects foreground applications (via native
/// AccessibilityService) and enforces per-app access policies.
abstract class AppLockRepository {
  Future<List<LockedApp>> getInstalledApps();
  Future<List<LockedApp>> getLockedApps();
  Future<void> setAppLocked(String packageName, bool locked);
  Future<void> setAppLockMode(String packageName, AppLockMode mode);
  Stream<String> foregroundAppChanges();
}
