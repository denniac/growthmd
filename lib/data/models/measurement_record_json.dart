import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurement_record.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Serializes a [MeasurementRecord] for the local store.
///
/// The full provenance of every point is kept - the indicator, the sex, the
/// published position and the `l`/`m`/`s` triple - so a saved result can be
/// read back without recalculating it against a standard that may have been
/// replaced since. The measurements are kept beside the result because the
/// history prints what the professional entered, not only what it scored.
final class MeasurementRecordJson {
  const MeasurementRecordJson._();

  static Map<String, dynamic> toJson(MeasurementRecord record) => {
    'id': record.id,
    'patientId': record.patientId,
    'measurements': {
      'weight': record.measurements.weight,
      'height': record.measurements.height,
      'headCircumference': ?record.measurements.headCircumference,
      'armCircumference': ?record.measurements.armCircumference,
      'tricepsSkinfold': ?record.measurements.tricepsSkinfold,
      'subscapularSkinfold': ?record.measurements.subscapularSkinfold,
      'lengthPosition': ?record.measurements.lengthPosition?.name,
    },
    'result': {
      'sex': record.result.profile.sex.name,
      'birthDate': record.result.profile.birthDate.toIso8601String(),
      'measurementDate': record.result.profile.measurementDate
          .toIso8601String(),
      'points': record.result.points.map(_pointToJson).toList(growable: false),
    },
  };

  static MeasurementRecord fromJson(Map<String, dynamic> json) {
    final measurements = json['measurements'] as Map;
    final result = json['result'] as Map;
    final profile = PatientProfile(
      sex: Sex.values.byName(result['sex'] as String),
      birthDate: DateTime.parse(result['birthDate'] as String),
      measurementDate: DateTime.parse(result['measurementDate'] as String),
    );

    return MeasurementRecord(
      id: json['id'] as String,
      patientId: json['patientId'] as int,
      measurements: Measurements(
        weight: (measurements['weight'] as num).toDouble(),
        height: (measurements['height'] as num).toDouble(),
        headCircumference: (measurements['headCircumference'] as num?)
            ?.toDouble(),
        armCircumference: (measurements['armCircumference'] as num?)
            ?.toDouble(),
        tricepsSkinfold: (measurements['tricepsSkinfold'] as num?)?.toDouble(),
        subscapularSkinfold: (measurements['subscapularSkinfold'] as num?)
            ?.toDouble(),
        lengthPosition: measurements['lengthPosition'] is String
            ? LengthMeasurementPosition.values.byName(
                measurements['lengthPosition'] as String,
              )
            : null,
      ),
      result: GrowthResult(
        profile: profile,
        points: (result['points'] as List)
            .map(
              (point) =>
                  _pointFromJson(Map<String, dynamic>.from(point as Map)),
            )
            .toList(growable: false),
      ),
    );
  }

  static Map<String, dynamic> _pointToJson(GrowthPoint point) => {
    'indicator': point.indicator.name,
    'sex': point.sex.name,
    'value': point.value,
    'referencePosition': point.referencePosition,
    'l': point.l,
    'm': point.m,
    's': point.s,
    'zScore': point.zScore,
    'percentile': point.percentile,
  };

  static GrowthPoint _pointFromJson(Map<String, dynamic> json) => GrowthPoint(
    indicator: GrowthIndicator.values.byName(json['indicator'] as String),
    sex: Sex.values.byName(json['sex'] as String),
    value: (json['value'] as num).toDouble(),
    referencePosition: (json['referencePosition'] as num).toDouble(),
    l: (json['l'] as num).toDouble(),
    m: (json['m'] as num).toDouble(),
    s: (json['s'] as num).toDouble(),
    zScore: (json['zScore'] as num).toDouble(),
    percentile: (json['percentile'] as num).toDouble(),
  );
}
