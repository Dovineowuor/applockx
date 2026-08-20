import 'package:equatable/equatable.dart';

enum TrustLevel { untrusted, verifying, trusted, locked }

enum AuthMethod { pin, biometric, passkey }

class AuthState extends Equatable {
  final TrustLevel trustLevel;
  final bool pinConfigured;
  final bool biometricEnabled;
  final bool passkeyEnabled;
  final bool onboardingCompleted;
  final int failedAttempts;
  final DateTime? lockoutUntil;

  const AuthState({
    this.trustLevel = TrustLevel.untrusted,
    this.pinConfigured = false,
    this.biometricEnabled = false,
    this.passkeyEnabled = false,
    this.onboardingCompleted = false,
    this.failedAttempts = 0,
    this.lockoutUntil,
  });

  bool get isLockedOut => lockoutUntil != null && DateTime.now().isBefore(lockoutUntil!);

  AuthState copyWith({
    TrustLevel? trustLevel,
    bool? pinConfigured,
    bool? biometricEnabled,
    bool? passkeyEnabled,
    bool? onboardingCompleted,
    int? failedAttempts,
    DateTime? lockoutUntil,
  }) {
    return AuthState(
      trustLevel: trustLevel ?? this.trustLevel,
      pinConfigured: pinConfigured ?? this.pinConfigured,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      passkeyEnabled: passkeyEnabled ?? this.passkeyEnabled,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockoutUntil: lockoutUntil,
    );
  }

  @override
  List<Object?> get props => [
        trustLevel,
        pinConfigured,
        biometricEnabled,
        passkeyEnabled,
        onboardingCompleted,
        failedAttempts,
        lockoutUntil,
      ];
}
