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
