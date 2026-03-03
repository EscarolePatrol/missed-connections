import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class FirestoreFailure extends Failure {
  const FirestoreFailure(super.message);
}

class LocationFailure extends Failure {
  const LocationFailure(super.message);
}

class ClaimFailure extends Failure {
  final int? attemptsRemaining;
  const ClaimFailure(super.message, {this.attemptsRemaining});

  @override
  List<Object?> get props => [message, attemptsRemaining];
}

class ModerationFailure extends Failure {
  const ModerationFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection.']);
}
