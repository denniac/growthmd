import 'package:growthmd/domain/models/patient.dart';

abstract interface class PatientRepository {
  Future<Patient> getPatient(int id);

  Future<List<Patient>> getPatients();

  /// Registers a new patient and returns the record the store now holds.
  ///
  /// The local record identifier is assigned by the repository.
  Future<Patient> createPatient({
    required String fullName,
    required DateTime birthDate,
    required Sex sex,
  });
}
