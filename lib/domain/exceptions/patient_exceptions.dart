class PatientNotFoundException implements Exception {
  final String message;

  PatientNotFoundException(this.message);
}

/// The locally stored patient roster could not be read or written.
///
/// Kept separate from [PatientNotFoundException]: an unreadable store is a
/// failure of the device, not the absence of a patient, and the two must not be
/// reported as the same thing.
class PatientStorageException implements Exception {
  final String message;

  PatientStorageException(this.message);

  @override
  String toString() => 'PatientStorageException: $message';
}
