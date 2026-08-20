import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Web platform database initialization.
///
/// Uses `sqflite_common_ffi_web` which provides an IndexedDB-backed
/// SQLite implementation via WebAssembly.
void initPlatformDatabase() {
  databaseFactory = databaseFactoryFfiWeb;
  debugPrint('AppLockX: web sqflite FFI-Web initialized');
}
