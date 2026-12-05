/// Source from which the user selects or captures a profile photo.
enum ProfilePhotoSource { camera, gallery }

/// Typed failure raised when picking or persisting a profile photo fails.
final class ProfilePhotoException implements Exception {
  const ProfilePhotoException(this.message);

  final String message;

  @override
  String toString() => 'ProfilePhotoException: $message';
}

/// Captures or selects a profile photo and persists a local copy on-device.
abstract interface class ProfilePhotoPicker {
  /// Prompts the user to pick or capture an image and copies it into app
  /// storage, returning the persisted file path or null when cancelled.
  Future<String?> pickAndPersistPhoto(ProfilePhotoSource source);

  /// Deletes a previously persisted profile photo if present.
  Future<void> deletePhoto(String path);
}
