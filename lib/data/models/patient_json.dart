import 'package:growthmd/domain/models/patient.dart';

/// Maps a [Patient] to and from the JSON the local store keeps.
///
/// The shape is stored locally with the record ID, name, birth date and sex.
/// Any legacy `'nuip'` keys in records from older app versions are safely
/// ignored on read.
final class PatientJson {
  const PatientJson._();

  static Patient fromJson(Map<String, dynamic> json) {
    return Patient(
      id: json['id'] as int,
      fullName: json['name'] as String,
      birthDate: DateTime.parse(json['birthDate'] as String),
      sex: Sex.values.byName(json['sex'] as String),
    );
  }

  static Map<String, dynamic> toJson(Patient patient) => {
    'id': patient.id,
    'name': patient.fullName,
    'birthDate': _isoDate(patient.birthDate),
    'sex': patient.sex.name,
  };

  static String _isoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '${date.year}-$month-$day';
  }
}
