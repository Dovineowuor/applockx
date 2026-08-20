import '../entities/protected_file.dart';

/// File Protection module contract — moves files into an encrypted,
/// app-scoped vault, hidden from the system gallery/file browser and
/// gated behind the Authentication Engine.
abstract class FileProtectionRepository {
  Future<List<ProtectedFile>> getProtectedFiles();
  Future<void> addFile(String fileName, ProtectedFileType type, int sizeBytes);
  Future<void> removeFile(String id);
  Future<int> get vaultCapacityBytes;
  Future<int> get usedBytes;
}
