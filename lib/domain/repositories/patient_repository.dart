import 'package:growthmd/features/patient/domain/patient.dart';

abstract interface class PatientRepository {
  Future<Patient> getPatient(int id);

  Future<List<Patient>> getPatients();

  /// Registers a new patient and returns the record the store now holds.
  ///
  /// The local record identifier is assigned by the repository. The NUIP is
  /// collected from the patient and stored as a separate value.
  Future<Patient> createPatient({
    required String fullName,
    required String nuip,
    required DateTime birthDate,
    required Sex sex,
  });
}
