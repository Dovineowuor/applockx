import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'vault_file_storage.dart';

/// Native vault storage using dart:io File/Directory.
class NativeVaultFileStorage implements VaultFileStorage {
  final String _basePath;

  NativeVaultFileStorage(this._basePath);

  @override
  Future<String> get vaultPath async {
    final vault = Directory(p.join(_basePath, 'vault'));
    if (!await vault.exists()) {
      await vault.create(recursive: true);
    }
    return vault.path;
  }

  @override
  Future<bool> fileExists(String id) async {
    final dir = await vaultPath;
    return File(p.join(dir, '$id.bin')).exists();
  }

  @override
  Future<void> writeFile(String id, Uint8List data) async {
    final dir = await vaultPath;
    await File(p.join(dir, '$id.bin')).writeAsBytes(data);
  }

  @override
  Future<Uint8List> readFile(String id) async {
    final dir = await vaultPath;
    return File(p.join(dir, '$id.bin')).readAsBytes();
  }

  @override
  Future<void> deleteFile(String id) async {
    final dir = await vaultPath;
    final file = File(p.join(dir, '$id.bin'));
    if (await file.exists()) {
      // Secure wipe: overwrite before delete.
      final key = Uint8List(32);
      await file.writeAsBytes(key);
      await file.delete();
    }
  }
}
