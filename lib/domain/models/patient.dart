import 'package:growthmd/domain/models/person.dart';

enum Sex { male, female }

/// The values collected when a new patient is registered.
///
/// The local record ID is assigned when the record is stored.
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
