import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/session.dart';

/// Manages the current trust session lifecycle: issue, extend, expire.
class SessionController extends StateNotifier<AppSession?> {
  Timer? _expiryTimer;
  SessionController() : super(null);

  void issue({Duration? duration}) {
    final now = DateTime.now();
    final expiry = now.add(duration ?? AppConstants.defaultSessionTrust);
    state = AppSession(
      token: _generateToken(),
      issuedAt: now,
      expiresAt: expiry,
      deviceIdentity: 'device-local', // replaced by native device identity bridge
    );
    _scheduleExpiry(expiry);
  }

  void extend(Duration extra) {
    final current = state;
    if (current == null) return;
    final newExpiry = current.expiresAt.add(extra);
    state = AppSession(
      token: current.token,
      issuedAt: current.issuedAt,
      expiresAt: newExpiry,
      deviceIdentity: current.deviceIdentity,
    );
    _scheduleExpiry(newExpiry);
  }

  void invalidate() {
    _expiryTimer?.cancel();
    state = null;
  }

  void _scheduleExpiry(DateTime expiry) {
    _expiryTimer?.cancel();
    final delay = expiry.difference(DateTime.now());
    if (delay.isNegative) {
      invalidate();
      return;
    }
    _expiryTimer = Timer(delay, invalidate);
  }

  String _generateToken() {
    final rand = Random.secure();
    return List.generate(32, (_) => rand.nextInt(16).toRadixString(16)).join();
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }
}

final sessionProvider = StateNotifierProvider<SessionController, AppSession?>((ref) {
  return SessionController();
});
