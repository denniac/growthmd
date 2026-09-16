import 'package:growthmd/features/patient/domain/patient.dart';

abstract interface class PatientRepository {
  Future<Patient> getPatient(int id);

  Future<List<Patient>> getPatients();
}
