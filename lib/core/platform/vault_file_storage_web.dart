import 'dart:typed_data';
import 'vault_file_storage.dart';

/// Web vault storage — in-memory (no native filesystem access on web).
/// Files are stored as metadata in SQLite; actual content cannot be
/// persisted to a vault directory on web.
class WebVaultFileStorage implements VaultFileStorage {
  final Map<String, Uint8List> _store = {};

  @override
  Future<String> get vaultPath async => '/web-vault';

  @override
  Future<bool> fileExists(String id) async => _store.containsKey(id);

  @override
  Future<void> writeFile(String id, Uint8List data) async {
    _store[id] = data;
  }

  @override
  Future<Uint8List> readFile(String id) async {
    final data = _store[id];
    if (data == null) throw Exception('File not found: $id');
    return data;
  }

  @override
  Future<void> deleteFile(String id) async {
    _store.remove(id);
  }
}
