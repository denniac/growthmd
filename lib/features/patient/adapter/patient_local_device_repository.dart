import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:growthmd/features/patient/application/exceptions.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

class PatientLocalDeviceRepository implements PatientRepository {
  @override
  Future<Patient> getPatient(int id) async {
    final String response = await rootBundle.loadString(
      'assets/data/patients.json',
    );
    final List<dynamic> data = json.decode(response);
    final patientData = data.firstWhere(
      (json) => json['id'] == id,
      orElse: () => null,
    );
    if (patientData != null) {
      return Patient(
        id: patientData['id'],
        fullName: patientData['name'],
        birthDate: DateTime.parse(patientData['birthDate']),
        sex: Sex.values.byName(patientData['sex']),
      );
    }
    throw PatientNotFoundException('Patient not found. Id: $id');
  }

  @override
  Future<List<Patient>> getPatients() async {
    final String response = await rootBundle.loadString(
      'assets/data/patients.json',
    );
    final List<dynamic> data = json.decode(response);
    return data
        .map(
          (json) => Patient(
            id: json['id'],
            fullName: json['name'],
            birthDate: DateTime.parse(json['birthDate']),
            sex: Sex.values.byName(json['sex']),
          ),
        )
        .toList();
  }
}
