import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

final _birthDate = DateTime.utc(2024, 3, 1);

final _patient = Patient(
  id: 1000000001,
  fullName: 'Ana Ruiz',
  birthDate: _birthDate,
  sex: Sex.female,
);

void main() {
  late MeasurementViewModel viewModel;

  setUp(() => viewModel = MeasurementViewModel());

  group('parseMeasurementValue', () {
    test('accepts a dot decimal', () {
      expect(MeasurementViewModel.parseMeasurementValue('7.5'), 7.5);
    });

    test('accepts a comma decimal, as a Spanish keyboard produces', () {
      expect(MeasurementViewModel.parseMeasurementValue('7,5'), 7.5);
    });

    test('trims surrounding whitespace', () {
      expect(MeasurementViewModel.parseMeasurementValue('  62  '), 62);
    });

    test('returns null for null, empty and whitespace-only input', () {
      expect(MeasurementViewModel.parseMeasurementValue(null), isNull);
      expect(MeasurementViewModel.parseMeasurementValue(''), isNull);
      expect(MeasurementViewModel.parseMeasurementValue('   '), isNull);
    });

    test('returns null for malformed input rather than guessing', () {
      expect(MeasurementViewModel.parseMeasurementValue('abc'), isNull);
      expect(MeasurementViewModel.parseMeasurementValue('7..5'), isNull);
    });

    test('does not accept a leading or trailing decimal separator', () {
      expect(MeasurementViewModel.parseMeasurementValue('7.'), 7.0);
      expect(MeasurementViewModel.parseMeasurementValue('.5'), 0.5);
    });
  });

  group('validate', () {
    test('accepts weight and height and reports the measurements', () {
      final validation = viewModel.validate(
        weightText: '7.2',
        heightText: '68',
        headCircumferenceText: '42.5',
      );

      expect(validation, isA<MeasurementValidationSuccess>());
      final measurements =
          (validation as MeasurementValidationSuccess).measurements;
      expect(measurements.weight, 7.2);
      expect(measurements.height, 68);
      expect(measurements.headCircumference, 42.5);
    });

    test('treats a blank head circumference as absent, not as an error', () {
      final validation = viewModel.validate(
        weightText: '7.2',
        heightText: '68',
        headCircumferenceText: '',
      );

      final measurements =
          (validation as MeasurementValidationSuccess).measurements;
      expect(measurements.headCircumference, isNull);
    });

    test('rejects a blank weight and points at the weight field', () {
      final validation = viewModel.validate(weightText: '  ', heightText: '68');

      expect(validation, isA<MeasurementValidationFailure>());
      final failure = validation as MeasurementValidationFailure;
      expect(failure.field, MeasurementField.weight);
      expect(failure.message, isNotEmpty);
    });

    test('rejects a zero weight', () {
      final validation = viewModel.validate(weightText: '0', heightText: '68');

      expect(
        (validation as MeasurementValidationFailure).field,
        MeasurementField.weight,
      );
    });

    test('rejects a negative weight', () {
      final validation = viewModel.validate(weightText: '-3', heightText: '68');

      expect(validation, isA<MeasurementValidationFailure>());
    });

    test('rejects a blank height and points at the height field', () {
      final validation = viewModel.validate(weightText: '7.2', heightText: '');

      final failure = validation as MeasurementValidationFailure;
      expect(failure.field, MeasurementField.height);
    });

    test('reports weight before height when both are missing', () {
      final validation = viewModel.validate(weightText: '', heightText: '');

      expect(
        (validation as MeasurementValidationFailure).field,
        MeasurementField.weight,
        reason: 'the first offending field should win',
      );
    });
  });

  group('validateAndCommit', () {
    test('stores the measurements and reports a result', () {
      final validation = viewModel.validateAndCommit(
        weightText: '7.2',
        heightText: '68',
      );

      expect(validation, isA<MeasurementValidationSuccess>());
      expect(viewModel.hasResult, isTrue);
      expect(viewModel.measurements?.weight, 7.2);
      expect(viewModel.measurements?.height, 68);
    });

    test('does not commit an invalid round', () {
      viewModel.validateAndCommit(weightText: '7.2', heightText: '68');

      final validation = viewModel.validateAndCommit(
        weightText: 'oops',
        heightText: '68',
      );

      expect(validation, isA<MeasurementValidationFailure>());
      expect(
        viewModel.measurements,
        const Measurements(weight: 7.2, height: 68),
        reason: 'a failed round must not wipe the previous valid result',
      );
    });

    test('starts with no result', () {
      expect(viewModel.hasResult, isFalse);
      expect(viewModel.measurements, isNull);
    });

    test('notifies listeners when a result is committed', () {
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      viewModel.validateAndCommit(weightText: '7.2', heightText: '68');

      expect(notifications, 1);
    });

    test('notifies listeners on a failed round too', () {
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      viewModel.validateAndCommit(weightText: '', heightText: '68');

      expect(notifications, 1);
      expect(viewModel.lastValidation, isA<MeasurementValidationFailure>());
    });
  });

  group('clearResult', () {
    test('drops the result but keeps the patient selection', () {
      viewModel.selectPatient(SelectedPatientByInstance(_patient));
      viewModel.validateAndCommit(weightText: '7.2', heightText: '68');

      viewModel.clearResult();

      expect(viewModel.hasResult, isFalse);
      expect(viewModel.measurements, isNull);
      expect(viewModel.lastValidation, isNull);
      expect(viewModel.patient, _patient);
    });
  });

  group('patient selection', () {
    test('a resolved instance exposes the patient', () {
      viewModel.selectPatient(SelectedPatientByInstance(_patient));

      expect(viewModel.patient, _patient);
      expect(viewModel.patientLabel, 'Ana Ruiz');
    });

    test('a free-text name exposes the label but no patient', () {
      viewModel.selectPatient(
        const SelectedPatientByName('Nombre Sin Resolver'),
      );

      expect(viewModel.patient, isNull);
      expect(viewModel.patientLabel, 'Nombre Sin Resolver');
    });

    test('no selection exposes neither', () {
      expect(viewModel.patient, isNull);
      expect(viewModel.patientLabel, isNull);
    });

    test('clearPatient drops the selection', () {
      viewModel.selectPatient(SelectedPatientByInstance(_patient));

      viewModel.clearPatient();

      expect(viewModel.patient, isNull);
      expect(viewModel.patientLabel, isNull);
    });

    test('selecting notifies listeners', () {
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      viewModel.selectPatient(const SelectedPatientByName('Ana'));

      expect(notifications, 1);
    });
  });
}
