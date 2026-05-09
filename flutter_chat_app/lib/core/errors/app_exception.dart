/// Typed exception hierarchy for the chat app.
///
/// WHY: FirebaseException messages are developer-facing.
/// By wrapping them here we:
///   1. Present friendly copy to the user
///   2. Keep all error-handling logic out of UI widgets
///   3. Make error states testable
abstract class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

/// Thrown when a Firebase Auth operation fails.
class AuthException extends AppException {
  const AuthException(super.message);

  factory AuthException.fromCode(String code) {
    switch (code) {
      case 'email-already-in-use':
        return const AuthException('This email is already registered.');
      case 'invalid-email':
        return const AuthException('Enter a valid email address.');
      case 'weak-password':
        return const AuthException('Password must be at least 6 characters.');
      case 'user-not-found':
        return const AuthException('No account found with this email.');
      case 'wrong-password':
      case 'invalid-credential':
        return const AuthException('Incorrect email or password.');
      case 'too-many-requests':
        return const AuthException('Too many attempts. Please try later.');
      case 'network-request-failed':
        return const AuthException('No internet connection.');
      default:
        return AuthException('Authentication error: $code');
    }
  }
}

/// Thrown when a Firestore or Storage operation fails.
class DatabaseException extends AppException {
  const DatabaseException(super.message);
}

/// Thrown when the user is not authenticated but tries a protected action.
class UnauthenticatedException extends AppException {
  const UnauthenticatedException()
      : super('You must be signed in to do this.');
}

/// Thrown when a required resource (user, conversation) is not found.
class NotFoundException extends AppException {
  const NotFoundException(super.message);
}

/// Thrown when a file upload fails.
class StorageException extends AppException {
  const StorageException(super.message);
}
