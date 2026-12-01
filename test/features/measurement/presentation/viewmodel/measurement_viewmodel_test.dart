import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

import '../../../../support/fake_who_standard_repository.dart';

final _birthDate = DateTime.utc(2024, 3, 1);

final _patient = Patient(
  id: 1000000001,
  fullName: 'Ana Ruiz',
  birthDate: _birthDate,
  sex: Sex.female,
);

/// Pinned so the age derived from [_birthDate] does not move with the wall
/// clock.
final _today = DateTime.utc(2025, 1, 1);

MeasurementViewModel viewModelWith({
  FakeWhoStandardRepository? standards,
  DateTime? today,
}) => MeasurementViewModel(
  GrowthCalculator(standards ?? FakeWhoStandardRepository()),
  clock: () => today ?? _today,
);

/// What the profile sheet produces for a patient who is not in the roster.
final _capturedProfile = PatientProfile(
  sex: Sex.male,
  birthDate: DateTime.utc(2024, 4, 1),
  measurementDate: DateTime.utc(2025, 1, 1),
);

const _capturedNuip = '0012345678';

void main() {
  late MeasurementViewModel viewModel;

  setUp(() => viewModel = viewModelWith());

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

    test('validates optional advanced measurements and posture', () {
      final valid = viewModel.validate(
        weightText: '9.5',
        heightText: '75',
        headCircumferenceText: '46',
        armCircumferenceText: '14.5',
        tricepsSkinfoldText: '8.2',
        subscapularSkinfoldText: '6.4',
        lengthPosition: LengthMeasurementPosition.recumbent,
      );

      expect(valid, isA<MeasurementValidationSuccess>());
      final m = (valid as MeasurementValidationSuccess).measurements;
      expect(m.armCircumference, 14.5);
      expect(m.tricepsSkinfold, 8.2);
      expect(m.subscapularSkinfold, 6.4);
      expect(m.lengthPosition, LengthMeasurementPosition.recumbent);
    });

    test('rejects invalid non-empty optional measurement fields', () {
      final armFail = viewModel.validate(
        weightText: '9.5',
        heightText: '75',
        armCircumferenceText: '0',
      );
      expect(
        (armFail as MeasurementValidationFailure).field,
        MeasurementField.armCircumference,
      );

      final tricepsFail = viewModel.validate(
        weightText: '9.5',
        heightText: '75',
        tricepsSkinfoldText: 'abc',
      );
      expect(
        (tricepsFail as MeasurementValidationFailure).field,
        MeasurementField.tricepsSkinfold,
      );

      final subscapularFail = viewModel.validate(
        weightText: '9.5',
        heightText: '75',
        subscapularSkinfoldText: '-2',
      );
      expect(
        (subscapularFail as MeasurementValidationFailure).field,
        MeasurementField.subscapularSkinfold,
      );
    });
  });

  group('validateAndCommit', () {
    test('stores the measurements and reports a valid round', () {
      final validation = viewModel.validateAndCommit(
        weightText: '7.2',
        heightText: '68',
      );

      expect(validation, isA<MeasurementValidationSuccess>());
      expect(viewModel.measurements?.weight, 7.2);
      expect(viewModel.measurements?.height, 68);
      expect(
        viewModel.hasResult,
        isFalse,
        reason: 'valid measurements are not percentiles yet',
      );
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
    test('drops the result but keeps the patient selection', () async {
      viewModel.selectPatient(SelectedPatientByInstance(_patient));
      viewModel.validateAndCommit(weightText: '7.2', heightText: '68');
      await viewModel.calculatePercentiles();

      expect(viewModel.hasResult, isTrue);

      viewModel.clearResult();

      expect(viewModel.hasResult, isFalse);
      expect(viewModel.result, isNull);
      expect(viewModel.measurements, isNull);
      expect(viewModel.lastValidation, isNull);
      expect(viewModel.patient, _patient);
    });
  });

  group('startNewMeasurement', () {
    test('drops the round while keeping the patient', () async {
      viewModel.selectPatient(SelectedPatientByInstance(_patient));
      viewModel.validateAndCommit(weightText: '7.2', heightText: '68');
      await viewModel.calculatePercentiles();

      expect(viewModel.hasResult, isTrue);

      viewModel.startNewMeasurement();

      expect(viewModel.result, isNull);
      expect(viewModel.measurements, isNull);
      expect(viewModel.lastValidation, isNull);
      expect(viewModel.patient, _patient);
    });

    test('keeps the profile captured for a patient outside the roster', () {
      viewModel.selectPatient(const SelectedPatientByName('Sin Registro'));
      viewModel.captureProfile(_capturedProfile, nuip: _capturedNuip);

      viewModel.startNewMeasurement();

      expect(viewModel.profile, _capturedProfile);
      expect(viewModel.requiresProfile, isFalse);
    });

    test('bumps the generation so the form can drop its text', () {
      final before = viewModel.measurementGeneration;

      viewModel.startNewMeasurement();

      expect(viewModel.measurementGeneration, before + 1);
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

    test('selecting a patient drops the demographics captured for another', () {
      viewModel.selectPatient(const SelectedPatientByName('Sin Registro'));
      viewModel.captureProfile(_capturedProfile, nuip: _capturedNuip);
      expect(viewModel.profile, _capturedProfile);

      viewModel.selectPatient(SelectedPatientByInstance(_patient));

      expect(
        viewModel.profile,
        isNot(_capturedProfile),
        reason: 'age and sex belong to the patient they were entered for',
      );
    });

    test('clearing the selection drops the captured demographics', () {
      viewModel.selectPatient(const SelectedPatientByName('Sin Registro'));
      viewModel.captureProfile(_capturedProfile, nuip: _capturedNuip);

      viewModel.clearPatient();

      expect(viewModel.profile, isNull);
      expect(viewModel.requiresProfile, isTrue);
    });
  });

  group('profile', () {
    test('a roster patient needs no profile: the record carries both', () {
      viewModel.selectPatient(SelectedPatientByInstance(_patient));

      expect(viewModel.requiresProfile, isFalse);
      expect(viewModel.profile?.sex, Sex.female);
      expect(
        viewModel.profile?.age,
        Age.fromDates(birthDate: _birthDate, measurementDate: _today),
      );
    });

    test('the age of a roster patient moves with the measurement date', () {
      final measurementDate = DateTime.utc(2024, 12, 1);
      final viewModel = viewModelWith(today: measurementDate);
      viewModel.selectPatient(SelectedPatientByInstance(_patient));

      expect(
        viewModel.profile?.age,
        Age.fromDates(birthDate: _birthDate, measurementDate: measurementDate),
      );
    });

    test('an unregistered patient has no profile until it is captured', () {
      viewModel.selectPatient(const SelectedPatientByName('Sin Registro'));

      expect(viewModel.profile, isNull);
      expect(viewModel.requiresProfile, isTrue);
    });

    test('a captured profile is exposed as captured', () {
      viewModel.selectPatient(const SelectedPatientByName('Sin Registro'));

      viewModel.captureProfile(_capturedProfile, nuip: _capturedNuip);

      expect(viewModel.requiresProfile, isFalse);
      expect(viewModel.profile, _capturedProfile);
    });

    test('captureProfile notifies listeners', () {
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      viewModel.captureProfile(_capturedProfile, nuip: _capturedNuip);

      expect(notifications, 1);
    });

    test('a birth date in the future falls back to the captured profile', () {
      // A record can only be born in the past; when it is not, the age it
      // implies is unusable and asking for one beats reporting a negative age.
      final viewModel = viewModelWith(today: DateTime.utc(2023, 1, 1));
      viewModel.selectPatient(
        SelectedPatientByInstance(
          Patient(
            id: 1000000009,
            fullName: 'Futuro Bebé',
            birthDate: _birthDate,
            sex: Sex.male,
          ),
        ),
      );
      viewModel.captureProfile(_capturedProfile, nuip: _capturedNuip);

      expect(viewModel.profile, _capturedProfile);
    });
  });

  group('calculatePercentiles', () {
    setUp(
      () => viewModel.validateAndCommit(weightText: '7.2', heightText: '68'),
    );

    test('publishes the percentiles of the committed measurements', () async {
      viewModel.selectPatient(SelectedPatientByInstance(_patient));

      final calculation = await viewModel.calculatePercentiles();

      expect(calculation, isA<GrowthCalculationSuccess>());
      expect(viewModel.hasResult, isTrue);
      expect(viewModel.result?.points, isNotEmpty);
      expect(
        viewModel.result?.profile.sex,
        Sex.female,
        reason: 'the standards were read for the record sex',
      );
    });

    test('works for a patient who confirmed their age and sex', () async {
      viewModel.selectPatient(const SelectedPatientByName('Sin Registro'));
      viewModel.captureProfile(_capturedProfile, nuip: _capturedNuip);

      final calculation = await viewModel.calculatePercentiles();

      expect(calculation, isA<GrowthCalculationSuccess>());
      expect(viewModel.result?.profile, _capturedProfile);
    });

    test(
      'reports a failure instead of calculating without a profile',
      () async {
        final calculation = await viewModel.calculatePercentiles();

        expect(calculation, isA<GrowthCalculationFailure>());
        expect(viewModel.hasResult, isFalse);
      },
    );

    test('reports a failure when nothing was measured', () async {
      final viewModel = viewModelWith();
      viewModel.selectPatient(SelectedPatientByInstance(_patient));

      final calculation = await viewModel.calculatePercentiles();

      expect(calculation, isA<GrowthCalculationFailure>());
    });

    test(
      'surfaces the typed standard failure and clears the stale result',
      () async {
        final viewModel = viewModelWith(
          standards: FakeWhoStandardRepository(
            failure: const WhoStandardOutOfRangeException(
              'No "weightForAge" standard covers position 72.0.',
            ),
          ),
        );
        viewModel.selectPatient(SelectedPatientByInstance(_patient));
        viewModel.validateAndCommit(weightText: '7.2', heightText: '68');

        final failure = await viewModel.calculatePercentiles();

        expect(
          failure,
          isA<GrowthCalculationFailure>().having(
            (outcome) => outcome.message,
            'message',
            contains('72.0'),
          ),
        );
        expect(
          viewModel.result,
          isNull,
          reason: 'a stale percentile must never be left on screen',
        );
      },
    );

    test('turns an unexpected error into a user-visible failure', () async {
      final viewModel = viewModelWith(
        standards: FakeWhoStandardRepository(failure: StateError('boom')),
      );
      viewModel.selectPatient(SelectedPatientByInstance(_patient));
      viewModel.validateAndCommit(weightText: '7.2', heightText: '68');

      final calculation = await viewModel.calculatePercentiles();

      expect(calculation, isA<GrowthCalculationFailure>());
      expect(viewModel.isCalculating, isFalse);
    });

    test('is not calculating once it settles', () async {
      viewModel.selectPatient(SelectedPatientByInstance(_patient));

      await viewModel.calculatePercentiles();

      expect(viewModel.isCalculating, isFalse);
    });
  });
}
