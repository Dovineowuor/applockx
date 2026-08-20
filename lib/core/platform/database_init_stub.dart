import 'package:flutter/foundation.dart';

/// Fallback — should never be called if conditional imports resolve correctly.
void initPlatformDatabase() {
  debugPrint('AppLockX: database_init_stub — no platform factory loaded');
}
