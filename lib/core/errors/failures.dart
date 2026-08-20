import 'package:equatable/equatable.dart';

/// Base failure type surfaced from the Security Core Engine up to the UI.
abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class LockoutFailure extends Failure {
  final Duration remaining;
  const LockoutFailure(super.message, this.remaining);

  @override
  List<Object?> get props => [message, remaining];
}

class PolicyFailure extends Failure {
  const PolicyFailure(super.message);
}

class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

class PlatformBridgeFailure extends Failure {
  const PlatformBridgeFailure(super.message);
}

class TamperDetectedFailure extends Failure {
  const TamperDetectedFailure(super.message);
}
