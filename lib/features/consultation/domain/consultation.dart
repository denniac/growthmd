import 'package:growthmd/features/consultation/domain/professional.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

enum PatientConsultationStatus { normal, supervise, alert }

class Consultation {
  final Patient patient;
  final Professional professional;
  final DateTime consultationDate;
  final String age;
  final String weight;
  final PatientConsultationStatus status;

  const Consultation({
    required this.patient,
    required this.professional,
    required this.consultationDate,
    required this.age,
    required this.weight,
    this.status = PatientConsultationStatus.normal,
  });
}
