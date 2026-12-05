import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/history/presentation/models/measurement_history_row.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/application/measurement_repository.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/domain/entities/measurement_record.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

final _patient = Patient(
  id: 1000000001,
  fullName: 'Ana Ruiz',
  birthDate: DateTime.utc(2024, 3, 1),
  sex: Sex.female,
);

GrowthPoint _point(GrowthIndicator indicator, double value, double z) {
  return GrowthPoint(
    indicator: indicator,
    sex: Sex.female,
    value: value,
    referencePosition: 15,
    l: 1,
    m: value - z,
    s: 1,
    zScore: z,
    percentile: 50,
  );
}

MeasurementRecord _record({
  String id = 'record-1',
  int patientId = 1000000001,
  DateTime? recordedAt,
  List<GrowthPoint>? points,
}) {
  final profile = PatientProfile(
    sex: Sex.female,
    birthDate: _patient.birthDate,
    measurementDate: recordedAt ?? DateTime.utc(2025, 6, 15, 14, 30),
  );

  return MeasurementRecord(
    id: id,
    patientId: patientId,
    measurements: const Measurements(weight: 7.4, height: 68),
    result: GrowthResult(profile: profile, points: points ?? const []),
  );
}

class _FakeMeasurementRepository implements MeasurementRepository {
  _FakeMeasurementRepository({this.result = const [], this.error});

  final List<MeasurementRecord> result;
  final Object? error;
  int calls = 0;

  @override
  Future<List<MeasurementRecord>> getAll() async {
    calls++;
    if (error != null) throw error!;
    return result;
  }

  @override
  Future<List<MeasurementRecord>> getForPatient(int patientId) =>
      throw UnimplementedError('not used by the history');

  @override
  Future<MeasurementRecord> save({
    required int patientId,
    required Measurements measurements,
    required GrowthResult result,
  }) => throw UnimplementedError('not used by the history');
}

class _FakePatientRepository implements PatientRepository {
  _FakePatientRepository({this.result = const [], this.error});

  final List<Patient> result;
  final Object? error;

  @override
  Future<Patient> getPatient(int id) =>
      throw UnimplementedError('not used by the history');

  @override
  Future<List<Patient>> getPatients() async {
    if (error != null) throw error!;
    return result;
  }

  @override
  Future<Patient> createPatient({
    required String fullName,
    required String nuip,
    required DateTime birthDate,
    required Sex sex,
  }) => throw UnimplementedError('not used by the history');
}

void main() {
  group('MeasurementHistoryRow', () {
    test('flattens the record and its patient into display data', () {
      final row = MeasurementHistoryRow.fromRecord(
        record: _record(
          points: [
            _point(GrowthIndicator.weightForAge, 7.4, 0.2),
            _point(GrowthIndicator.lengthForAge, 68, 2.4),
          ],
        ),
        patient: _patient,
      );

      expect(row.patientName, 'Ana Ruiz');
      expect(row.dateLabel, '2025-06-15 14:30');
      expect(row.ageLabel, isNotEmpty);
      expect(row.summary, '7.4 kg · 68 cm');
      expect(row.sex, Sex.female);
    });

    test('reports the most severe state of the round', () {
      final row = MeasurementHistoryRow.fromRecord(
        record: _record(
          points: [
            _point(GrowthIndicator.weightForAge, 7.4, 0.2),
            _point(GrowthIndicator.lengthForAge, 68, 1.4),
            _point(GrowthIndicator.headCircumferenceForAge, 42, 2.4),
          ],
        ),
        patient: _patient,
      );

      expect(row.status, GrowthStatus.alert);
    });

    test('includes the head circumference when it was measured', () {
      final record = _record();

      final row = MeasurementHistoryRow.fromRecord(
        record: MeasurementRecord(
          id: record.id,
          patientId: record.patientId,
          measurements: const Measurements(
            weight: 7.4,
            height: 68,
            headCircumference: 42,
          ),
          result: record.result,
        ),
        patient: _patient,
      );

      expect(row.summary, '7.4 kg · 68 cm · PC 42 cm');
    });

    test('falls back to the id when the patient is not in the roster', () {
      final row = MeasurementHistoryRow.fromRecord(
        record: _record(patientId: 1000000009),
      );

      expect(row.patientName, 'Paciente 1000000009');
      expect(row.patient.id, 1000000009);
    });
  });

  group('loadMeasurements', () {
    test('starts empty and not loading', () {
      final viewModel = HistoryViewModel(
        _FakeMeasurementRepository(),
        _FakePatientRepository(),
      );

      expect(viewModel.rows, isEmpty);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.error, isNull);
    });

    test('maps the saved rounds and notifies', () async {
      final viewModel = HistoryViewModel(
        _FakeMeasurementRepository(result: [_record()]),
        _FakePatientRepository(result: [_patient]),
      );
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      await viewModel.loadMeasurements();

      expect(viewModel.rows, hasLength(1));
      expect(viewModel.rows.single.patientName, 'Ana Ruiz');
      expect(viewModel.error, isNull);
      expect(notifications, 2, reason: 'one for loading, one for the result');
    });

    test('does not reload once rows are present', () async {
      final repository = _FakeMeasurementRepository(result: [_record()]);
      final viewModel = HistoryViewModel(
        repository,
        _FakePatientRepository(result: [_patient]),
      );

      await viewModel.loadMeasurements();
      await viewModel.loadMeasurements();

      expect(
        repository.calls,
        1,
        reason: 'a rebuild must not restart the load',
      );
    });

    test('force reloads', () async {
      final repository = _FakeMeasurementRepository(result: [_record()]);
      final viewModel = HistoryViewModel(
        repository,
        _FakePatientRepository(result: [_patient]),
      );

      await viewModel.loadMeasurements();
      await viewModel.loadMeasurements(force: true);

      expect(repository.calls, 2);
    });

    test('a failure surfaces as an error, not as an empty list', () async {
      final viewModel = HistoryViewModel(
        _FakeMeasurementRepository(error: Exception('boom')),
        _FakePatientRepository(result: [_patient]),
      );

      await viewModel.loadMeasurements();

      expect(viewModel.error, isNotNull);
      expect(viewModel.rows, isEmpty);
      expect(viewModel.isLoading, isFalse);
    });

    test('a patient lookup failure is reported too', () async {
      final viewModel = HistoryViewModel(
        _FakeMeasurementRepository(result: [_record()]),
        _FakePatientRepository(error: Exception('boom')),
      );

      await viewModel.loadMeasurements();

      expect(viewModel.error, isNotNull);
      expect(viewModel.rows, isEmpty);
    });

    test('an empty history is not an error', () async {
      final viewModel = HistoryViewModel(
        _FakeMeasurementRepository(),
        _FakePatientRepository(result: [_patient]),
      );

      await viewModel.loadMeasurements();

      expect(viewModel.error, isNull);
      expect(viewModel.rows, isEmpty);
    });
  });

  group('name filtering', () {
    final secondPatient = Patient(
      id: 1000000002,
      fullName: 'Sofía Núñez',
      birthDate: DateTime.utc(2024, 5, 1),
      sex: Sex.female,
    );

    test('returns all rows when query is empty or whitespace', () async {
      final viewModel = HistoryViewModel(
        _FakeMeasurementRepository(
          result: [
            _record(id: 'r1', patientId: _patient.id),
            _record(id: 'r2', patientId: secondPatient.id),
          ],
        ),
        _FakePatientRepository(result: [_patient, secondPatient]),
      );

      await viewModel.loadMeasurements();

      expect(viewModel.searchQuery, isEmpty);
      expect(viewModel.hasSearchQuery, isFalse);
      expect(viewModel.filteredRows, hasLength(2));

      viewModel.setSearchQuery('   ');
      expect(viewModel.hasSearchQuery, isFalse);
      expect(viewModel.filteredRows, hasLength(2));
    });

    test(
      'matches patient names case-, accent-, and whitespace-insensitively',
      () async {
        final viewModel = HistoryViewModel(
          _FakeMeasurementRepository(
            result: [
              _record(id: 'r1', patientId: _patient.id),
              _record(id: 'r2', patientId: secondPatient.id),
            ],
          ),
          _FakePatientRepository(result: [_patient, secondPatient]),
        );

        await viewModel.loadMeasurements();

        viewModel.setSearchQuery('sofia');
        expect(viewModel.filteredRows.map((r) => r.patientName), [
          'Sofía Núñez',
        ]);

        viewModel.setSearchQuery('nunez');
        expect(viewModel.filteredRows.map((r) => r.patientName), [
          'Sofía Núñez',
        ]);

        viewModel.setSearchQuery('  ANA   ruiz  ');
        expect(viewModel.filteredRows.map((r) => r.patientName), ['Ana Ruiz']);
      },
    );

    test(
      'returns empty filteredRows when unmatched while keeping rows intact',
      () async {
        final viewModel = HistoryViewModel(
          _FakeMeasurementRepository(result: [_record()]),
          _FakePatientRepository(result: [_patient]),
        );

        await viewModel.loadMeasurements();
        viewModel.setSearchQuery('Carlos');

        expect(viewModel.rows, hasLength(1));
        expect(viewModel.filteredRows, isEmpty);
      },
    );

    test(
      'only notifies when query changes and clearSearch restores all rows',
      () async {
        final viewModel = HistoryViewModel(
          _FakeMeasurementRepository(
            result: [
              _record(id: 'r1', patientId: _patient.id),
              _record(id: 'r2', patientId: secondPatient.id),
            ],
          ),
          _FakePatientRepository(result: [_patient, secondPatient]),
        );

        await viewModel.loadMeasurements();

        var notifications = 0;
        viewModel.addListener(() => notifications++);

        viewModel.setSearchQuery('ana');
        viewModel.setSearchQuery('ana');
        expect(notifications, 1);
        expect(viewModel.filteredRows, hasLength(1));

        viewModel.clearSearch();
        expect(notifications, 2);
        expect(viewModel.searchQuery, isEmpty);
        expect(viewModel.filteredRows, hasLength(2));
      },
    );

    test('preserves active searchQuery on forced reload', () async {
      final viewModel = HistoryViewModel(
        _FakeMeasurementRepository(
          result: [
            _record(id: 'r1', patientId: _patient.id),
            _record(id: 'r2', patientId: secondPatient.id),
          ],
        ),
        _FakePatientRepository(result: [_patient, secondPatient]),
      );

      await viewModel.loadMeasurements();
      viewModel.setSearchQuery('sofia');

      await viewModel.loadMeasurements(force: true);

      expect(viewModel.searchQuery, 'sofia');
      expect(viewModel.rows, hasLength(2));
      expect(viewModel.filteredRows.map((r) => r.patientName), ['Sofía Núñez']);
    });
  });
}
