import 'package:flutter/foundation.dart';
import 'vault_file_storage.dart';
import 'vault_file_storage_native.dart';

/// Native factory — returns filesystem-backed vault storage.
VaultFileStorage createVaultStorage(String basePath) {
  debugPrint('AppLockX: native vault storage (filesystem)');
  return NativeVaultFileStorage(basePath);
}
