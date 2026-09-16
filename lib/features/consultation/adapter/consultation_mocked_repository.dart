import 'dart:math' show Random;

import 'package:growthmd/features/consultation/application/consultation_repository.dart';
import 'package:growthmd/features/consultation/domain/consultation.dart'
    show Consultation, PatientConsultationStatus;
import 'package:growthmd/features/consultation/domain/professional.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

class ConsultationMockedRepository implements ConsultationRepository {
  final PatientRepository patientRepository;

  ConsultationMockedRepository({required this.patientRepository});

  @override
  Future<List<Consultation>> getRecentConsultations(int limit) async {
    final patients = await patientRepository.getPatients();
    final professional = await getLoggedInProfessional();

    return patients
        .take(limit)
        .map((patient) => _assignPatientConsultation(patient, professional))
        .toList();
  }

  Consultation _assignPatientConsultation(
    Patient patient,
    Professional professional,
  ) {
    final consultatioDate = randomDate(patient.birthDate, DateTime(2026, 8, 8));
    final strAge =
        '${Age.fromDates(birthDate: patient.birthDate, measurementDate: consultatioDate)} meses';
    return Consultation(
      patient: patient,
      professional: professional,
      consultationDate: consultatioDate,
      age: strAge,
      weight: '10.2 kg, 82 cm, PC 47 cm',
      status: randomStatus(),
    );
  }

  DateTime randomDate(DateTime start, DateTime end) {
    final random = Random();

    final differenceInDays = end.difference(start).inDays;

    final randomDays = random.nextInt(differenceInDays + 1);

    return start.add(Duration(days: randomDays));
  }

  PatientConsultationStatus randomStatus() {
    final random = Random();
    final status = PatientConsultationStatus
        .values[random.nextInt(PatientConsultationStatus.values.length)];
    return status;
  }

  int differenceInMonths(DateTime start, DateTime end) {
    return (end.year - start.year) * 12 + end.month - start.month;
  }

  @override
  Future<Professional> getLoggedInProfessional() {
    return Future.value(
      Professional(
        id: 1234567890,
        fullName: "Elizabet Moros",
        birthDate: DateTime(1960, 1, 1),
      ),
    );
  }
}
