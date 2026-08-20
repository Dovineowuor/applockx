import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/auth_state.dart';
import '../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepositoryImpl(
      activityLog: ref.watch(activityLogRepositoryProvider),
    ));

/// Whether the device has biometric hardware and enrolled biometrics.
final biometricsAvailableProvider = FutureProvider<bool>((ref) async {
  return ref.watch(authRepositoryProvider).canCheckBiometrics();
});

final authStateProvider = StateNotifierProvider<AuthStateNotifier, AsyncValue<AuthState>>((ref) {
  return AuthStateNotifier(ref.watch(authRepositoryProvider));
});

class AuthStateNotifier extends StateNotifier<AsyncValue<AuthState>> {
  final AuthRepository _repository;
  AuthStateNotifier(this._repository) : super(const AsyncValue.loading()) {
    refresh();
  }

  /// Re-reads persisted config (PIN configured / biometric / passkey /
  /// lockout) from the repository. `AuthRepository.getAuthState()` only
  /// knows about persisted settings — trust is a runtime/session concept —
  /// so the currently-held trust level is carried forward explicitly here.
  /// Without this, any settings change (which calls refresh()) would silently
  /// downgrade an unlocked session back to untrusted.
  Future<void> refresh() async {
    final previousTrust = state.value?.trustLevel ?? TrustLevel.untrusted;
    state = const AsyncValue.loading();
    try {
      final authState = await _repository.getAuthState();
      state = AsyncValue.data(authState.copyWith(trustLevel: previousTrust));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> setupPin(String pin) async {
    await _repository.setupPin(pin);
    await refresh();
    // Confirming the PIN twice during setup is itself a valid identity
    // proof — auto-trust so the caller's navigation to the dashboard isn't
    // immediately reverted by the zero-trust redirect.
    state = AsyncValue.data(
      (state.value ?? const AuthState()).copyWith(trustLevel: TrustLevel.trusted),
    );
  }

  Future<bool> unlockWithPin(String pin) async {
    final current = state.value;
    if (current != null && current.isLockedOut) return false;

    final ok = await _repository.verifyPin(pin);
    if (ok) {
      await _repository.resetFailedAttempts();
      state = AsyncValue.data(
        (state.value ?? const AuthState()).copyWith(trustLevel: TrustLevel.trusted),
      );
    } else {
      await _repository.recordFailedAttempt();
      await refresh();
    }
    return ok;
  }

  Future<bool> unlockWithBiometric() async {
    final ok = await _repository.verifyBiometric();
    if (ok) {
      state = AsyncValue.data(
        (state.value ?? const AuthState()).copyWith(trustLevel: TrustLevel.trusted),
      );
    }
    return ok;
  }

  Future<void> lock() async {
    state = AsyncValue.data(
      (state.value ?? const AuthState()).copyWith(trustLevel: TrustLevel.untrusted),
    );
  }

  Future<void> toggleBiometric(bool enabled) async {
    if (enabled) {
      final available = await _repository.canCheckBiometrics();
      if (!available) return;
    }
    await _repository.setBiometricEnabled(enabled);
    await refresh();
  }

  Future<void> togglePasskey(bool enabled) async {
    await _repository.setPasskeyEnabled(enabled);
    await refresh();
  }

  Future<void> completeOnboarding() async {
    await _repository.completeOnboarding();
    await refresh();
  }

  /// Wipes all stored credentials (PIN, biometric flag, lockout state,
  /// onboarding flag) and resets to a fresh state. Used for the "Start
  /// Fresh" recovery path on the unlock screen.
  Future<void> wipeAndReset() async {
    await _repository.wipeCredentials();
    await refresh();
  }
}
