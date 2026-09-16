class PatientNotFoundException implements Exception {
  final String message;

  PatientNotFoundException(this.message);
}
