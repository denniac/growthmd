/// Failures raised while resolving WHO growth standards.
///
/// A clinical tool must never silently substitute a missing standard: an empty
/// result is indistinguishable from a valid one and would yield a wrong
/// percentile. Every absence is therefore reported as a typed failure.
sealed class WhoStandardsException implements Exception {
  const WhoStandardsException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The bundled WHO standards asset is missing or could not be read.
final class WhoStandardsUnavailableException extends WhoStandardsException {
  const WhoStandardsUnavailableException(super.message);
}

/// The bundled WHO standards asset does not match the expected schema.
final class WhoStandardsFormatException extends WhoStandardsException {
  const WhoStandardsFormatException(super.message);
}

/// The requested indicator or sex is not present in the standards asset.
final class WhoStandardNotAvailableException extends WhoStandardsException {
  const WhoStandardNotAvailableException(super.message);
}

/// No standard covers the requested age or length/height position.
final class WhoStandardOutOfRangeException extends WhoStandardsException {
  const WhoStandardOutOfRangeException(super.message);
}

/// A saved measurement round could not be read or written on the device.
///
/// A failed write is a real loss and must reach the professional; a failed read
/// must not masquerade as an empty history, because "nothing was saved" and
/// "the store could not be opened" call for different answers.
final class MeasurementStorageException implements Exception {
  const MeasurementStorageException(this.message);

  final String message;

  @override
  String toString() => 'MeasurementStorageException: $message';
}
