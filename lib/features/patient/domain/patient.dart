import 'package:growthmd/features/patient/domain/person.dart';

enum Sex { male, female }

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
