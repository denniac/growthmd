import 'package:growthmd/features/patient/domain/person.dart';

class Professional extends Person {
  const Professional({
    required super.id,
    super.idType = IDType.cc,
    required super.fullName,
    required super.birthDate,
  });
}
