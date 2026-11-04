import 'package:growthmd/features/patient/domain/person.dart';

enum Sex { male, female }

/// The three values a new patient is registered with: name, birth date and sex.
///
/// The identifier is deliberately absent: it is assigned when the record is
/// stored, so the form never has to invent one.
final class PatientDraft {
  const PatientDraft({
    required this.fullName,
    required this.birthDate,
    required this.sex,
  });

  final String fullName;
  final DateTime birthDate;
  final Sex sex;
}

class Patient extends Person {
  final Sex sex;

  const Patient({
    required this.sex,
    required super.id,
    super.idType = IDType.nuip,
    required super.fullName,
    required super.birthDate,
  });
}
