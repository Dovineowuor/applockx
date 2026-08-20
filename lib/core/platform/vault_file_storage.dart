import 'dart:typed_data';

/// Platform-abstracted file storage for the encrypted vault.
abstract class VaultFileStorage {
  Future<String> get vaultPath;
  Future<bool> fileExists(String id);
  Future<void> writeFile(String id, Uint8List data);
  Future<Uint8List> readFile(String id);
  Future<void> deleteFile(String id);
}
