import 'package:growthmd/features/patient/domain/patient.dart';

abstract interface class PatientRepository {
  Future<Patient> getPatient(int id);

  Future<List<Patient>> getPatients();

  /// Registers a new patient and returns the record the store now holds.
  ///
  /// The identifier is assigned by the repository, so a caller that only has
  /// the three values FR-001 asks for - name, birth date and sex - does not have
  /// to invent one.
  Future<Patient> createPatient({
    required String fullName,
    required DateTime birthDate,
    required Sex sex,
  });
}
