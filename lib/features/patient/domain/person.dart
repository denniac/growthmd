enum IDType { cc, ce, nit, nuip, passport, ti }

class Person {
  final int id;
  final IDType idType;
  final String fullName;
  final DateTime birthDate;

  const Person({
    required this.id,
    required this.idType,
    required this.fullName,
    required this.birthDate,
  });
}
