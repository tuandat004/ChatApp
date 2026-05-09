/// Failure is the UI-facing representation of an error.
///
/// WHY Failure vs Exception?
/// → Exceptions cross layer boundaries during execution.
/// → Failures are VALUE OBJECTS returned from repositories.
///   They can be pattern-matched, compared, and displayed safely.
///
/// With Riverpod's AsyncValue we rarely need Failure directly,
/// but having it makes the architecture explicit and testable.
class Failure {
  final String message;
  const Failure(this.message);

  @override
  String toString() => 'Failure($message)';

  @override
  bool operator ==(Object other) =>
      other is Failure && other.message == message;

  @override
  int get hashCode => message.hashCode;
}

/// Auth-specific failure.
class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

/// Database / Firestore failure.
class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}

/// Storage / upload failure.
class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

/// Network connectivity failure.
class NetworkFailure extends Failure {
  const NetworkFailure() : super('No internet connection. Please check your network.');
}
