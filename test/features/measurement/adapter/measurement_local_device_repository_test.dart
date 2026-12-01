import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/adapter/models/measurement_record_json.dart';
import 'package:growthmd/features/measurement/adapter/repositories/measurement_local_device_repository.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurement_record.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

import '../../../support/fake_local_store.dart';

void main() {
  final profile = PatientProfile(
    sex: Sex.female,
    birthDate: DateTime.utc(2024, 1, 1),
    measurementDate: DateTime.utc(2025, 1, 1),
  );

  test(
    'round-trips posture, arm circumference and skinfolds through local store',
    () async {
      final store = FakeLocalStore();
      final repository = MeasurementLocalDeviceRepository(
        store: store,
        clock: () => DateTime.utc(2025, 1, 1, 10),
      );

      const measurements = Measurements(
        weight: 9.2,
        height: 75.0,
        headCircumference: 45.2,
        armCircumference: 14.5,
        tricepsSkinfold: 8.5,
        subscapularSkinfold: 6.5,
        lengthPosition: LengthMeasurementPosition.recumbent,
      );

      final result = GrowthResult(
        profile: profile,
        points: const [
          GrowthPoint(
            indicator: GrowthIndicator.weightForLength,
            sex: Sex.female,
            value: 9.2,
            referencePosition: 75.0,
            l: -0.3,
            m: 9.2,
            s: 0.08,
            zScore: 0.0,
            percentile: 50.0,
          ),
        ],
      );

      await repository.save(
        patientId: 1000000001,
        measurements: measurements,
        result: result,
      );

      final restored = await MeasurementLocalDeviceRepository(
        store: store,
      ).getAll();

      expect(restored, hasLength(1));
      expect(restored.single.measurements, measurements);
      expect(
        restored.single.result.points.single.indicator,
        GrowthIndicator.weightForLength,
      );
    },
  );

  test('deserializes legacy records without posture or advanced fields', () {
    final record = MeasurementRecordJson.fromJson({
      'id': 'legacy-1',
      'patientId': 1000000001,
      'measurements': {'weight': 7.5, 'height': 67.0},
      'result': {
        'sex': 'female',
        'birthDate': '2024-01-01T00:00:00.000Z',
        'measurementDate': '2024-10-01T00:00:00.000Z',
        'points': [
          {
            'indicator': 'weightForAge',
            'sex': 'female',
            'value': 7.5,
            'referencePosition': 9.0,
            'l': 0.0,
            'm': 7.5,
            's': 0.1,
            'zScore': 0.0,
            'percentile': 50.0,
          },
        ],
      },
    });

    expect(record, isA<MeasurementRecord>());
    expect(record.measurements.weight, 7.5);
    expect(record.measurements.lengthPosition, isNull);
    expect(record.measurements.armCircumference, isNull);
    expect(record.measurements.tricepsSkinfold, isNull);
    expect(record.measurements.subscapularSkinfold, isNull);
  });
}
