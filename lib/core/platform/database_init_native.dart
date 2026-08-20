import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Native platform database initialization.
///
/// On Android/iOS the default sqflite factory works out of the box.
/// On desktop (Linux/Windows/macOS) we need `sqflite_common_ffi` which
/// bundles a native SQLite library.
void initPlatformDatabase() {
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    debugPrint('AppLockX: desktop sqflite FFI initialized');
  }
  // Android/iOS: no action needed — sqflite plugin handles it.
}
