import 'package:flutter/foundation.dart';
import 'vault_file_storage.dart';
import 'vault_file_storage_web.dart';

/// Web factory — returns in-memory vault storage.
VaultFileStorage createVaultStorage(String basePath) {
  debugPrint('AppLockX: web vault storage (in-memory)');
  return WebVaultFileStorage();
}
