/// Cross-platform database initialization.
///
/// Uses conditional imports to load the correct sqflite factory:
/// - **Web**: `sqflite_common_ffi_web` (IndexedDB-backed)
/// - **Desktop** (Linux/Windows/macOS): `sqflite_common_ffi` (native SQLite)
/// - **Mobile** (Android/iOS): default factory (no-op)
library;

export 'database_init_stub.dart'
    if (dart.library.io) 'database_init_native.dart'
    if (dart.library.js_interop) 'database_init_web.dart';
