import 'package:equatable/equatable.dart';

/// Session Manager entity — temporary trust states with expiration control.
/// Session tokens are bound to device identity and expiration constraints
/// per the whitepaper's Security Model.
class AppSession extends Equatable {
  final String token;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final String deviceIdentity;

  const AppSession({
    required this.token,
    required this.issuedAt,
    required this.expiresAt,
    required this.deviceIdentity,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  Duration get remaining => expiresAt.difference(DateTime.now());

  @override
  List<Object?> get props => [token, issuedAt, expiresAt, deviceIdentity];
}
