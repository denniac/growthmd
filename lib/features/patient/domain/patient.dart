import 'package:growthmd/features/patient/domain/person.dart';

enum Sex { male, female }

/// The values collected when a new patient is registered.
///
/// The local record ID is assigned when the record is stored; the NUIP is
/// collected as a separate value.
final class PatientDraft {
  const PatientDraft({
    required this.fullName,
    required this.nuip,
    required this.birthDate,
    required this.sex,
  });

  final String fullName;
  final String nuip;
  final DateTime birthDate;
  final Sex sex;
}

class Patient extends Person {
  final Sex sex;
  final String nuip;

  const Patient({
    required this.sex,
    this.nuip = '',
    required super.id,
    super.idType = IDType.nuip,
    required super.fullName,
    required super.birthDate,
  });
}
