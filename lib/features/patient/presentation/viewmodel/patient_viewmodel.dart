import 'package:flutter/foundation.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

class PatientViewModel extends ChangeNotifier {
  PatientViewModel(this._service);

  final PatientRepository _service;

  List<Patient> patients = [];

  Future<void> loadPatients() async {
    patients = await _service.getPatients();
    notifyListeners();
  }
}
