/// Base exception for recoverable Pixora domain and storage errors.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Raised when reading or writing local profile data fails.
final class ProfileStorageException extends AppException {
  const ProfileStorageException(super.message);
}

/// Raised when user-provided profile fields fail validation.
final class ProfileValidationException extends AppException {
  const ProfileValidationException(super.message);
}

/// Raised when accessing permissions, picking, or importing local photos fails.
final class PhotoImportException extends AppException {
  const PhotoImportException(super.message);
}
