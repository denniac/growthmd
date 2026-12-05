import 'package:flutter/foundation.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/application/measurement_repository.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurement_record.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Which measurement input a validation failure points at, so the view can
/// move focus to the offending field.
enum MeasurementField {
  weight,
  height,
  headCircumference,
  armCircumference,
  tricepsSkinfold,
  subscapularSkinfold,
}

/// The autocomplete yields either a free-text name that may not match any
/// stored patient, or a resolved [Patient]. The distinction drives what
/// happens on calculate: a resolved patient produces a result, a typed name
/// needs identity confirmation first.
sealed class SelectedPatient {
  const SelectedPatient();

  String get label;
}

class SelectedPatientByName extends SelectedPatient {
  const SelectedPatientByName(this.name);

  final String name;

  @override
  String get label => name;
}

class SelectedPatientByInstance extends SelectedPatient {
  const SelectedPatientByInstance(this.patient);

  final Patient patient;

  @override
  String get label => patient.fullName;
}

/// Outcome of validating the raw measurement text fields.
sealed class MeasurementValidation {
  const MeasurementValidation();
}

class MeasurementValidationSuccess extends MeasurementValidation {
  const MeasurementValidationSuccess(this.measurements);

  final Measurements measurements;
}

class MeasurementValidationFailure extends MeasurementValidation {
  const MeasurementValidationFailure({
    required this.field,
    required this.message,
  });

  final MeasurementField field;
  final String message;
}

/// Outcome of running the WHO calculation for the current round.
sealed class GrowthCalculation {
  const GrowthCalculation();
}

class GrowthCalculationSuccess extends GrowthCalculation {
  const GrowthCalculationSuccess(this.result);

  final GrowthResult result;
}

/// The calculation could not produce a result. The message is written to be
/// shown to the professional as-is, because a clinical tool must never fall
/// back to a plausible-looking number.
class GrowthCalculationFailure extends GrowthCalculation {
  const GrowthCalculationFailure(this.message);

  final String message;
}

/// Session state for a single measurement round trip: the patient the
/// measurements belong to, the validated result, the computed WHO percentiles,
/// and the patient selection in progress.
///
/// This replaces passing `patient` and `measurements` down through the
/// navigation shell, which meant the results tab silently lost them whenever
/// it was reached by tapping the tab rather than by calculating.
class MeasurementViewModel extends ChangeNotifier {
  MeasurementViewModel(
    this._calculator, {
    this.clock = DateTime.now,
    this.patientRepository,
    this.measurementRepository,
  });

  final GrowthCalculator _calculator;

  /// Registers a patient that was typed into the autocomplete but is not in the
  /// roster yet, so a round can always be saved against a real patient.
  final PatientRepository? patientRepository;

  /// Persists a calculated round and reads back the child's trajectory.
  final MeasurementRepository? measurementRepository;

  /// Source of "today" for the age derived from a birth date. Injectable so a
  /// test can pin the measurement date instead of moving with the wall clock.
  final DateTime Function() clock;

  SelectedPatient? _selectedPatient;
  Measurements? _measurements;
  MeasurementValidation? _lastValidation;
  PatientProfile? _capturedProfile;
  String? _capturedNuip;
  GrowthResult? _result;
  List<GrowthPoint> _trajectory = const [];
  String? _persistenceError;
  bool _isCalculating = false;

  /// The patient resolved from the roster, if any. A free-text name that was
  /// never matched does not produce one.
  Patient? get patient => _selectedPatient is SelectedPatientByInstance
      ? (_selectedPatient! as SelectedPatientByInstance).patient
      : null;

  /// The label to show for the current patient selection, whether resolved or
  /// still unconfirmed.
  String? get patientLabel => _selectedPatient?.label;

  /// The demographics the WHO standards are read for.
  ///
  /// A roster patient already carries them, so they are derived from the
  /// record: sex from the patient, age from the birth date. For a patient who
  /// is not in the roster, they come from the profile sheet. When neither
  /// source can supply them the profile is null and the calculation cannot run.
  PatientProfile? get profile {
    final registered = patient;

    if (registered == null) return _capturedProfile;

    // The unchecked constructor on purpose: an age past the WHO coverage is a
    // real child in the roster, and the calculation is what has to report it as
    // a typed failure rather than sending the professional back to ask for a
    // birth date the record already holds.
    final fromRecord = _profileFromBirthDate(registered);

    return fromRecord ?? _capturedProfile;
  }

  /// True while the calculation still needs the age and the sex, which is the
  /// case for a patient who is not in the roster and has not confirmed them.
  bool get requiresProfile => profile == null;

  Measurements? get measurements => _measurements;

  MeasurementValidation? get lastValidation => _lastValidation;

  /// The WHO percentiles of the last successful calculation, if any.
  GrowthResult? get result => _result;

  /// True once the WHO percentiles of a round have been computed; drives the
  /// results tab between the empty state and the result.
  bool get hasResult => _result != null;

  /// Every saved point of the patient being measured, oldest first.
  ///
  /// A single round is one point; the chart reads this list to draw the child's
  /// trajectory when the history holds several rounds.
  List<GrowthPoint> get trajectory => _trajectory;

  /// Why the last calculated round could not be saved, written to be shown
  /// as-is. The result itself is still valid and stays on screen.
  String? get persistenceError => _persistenceError;

  void clearPersistenceError() {
    if (_persistenceError == null) return;

    _persistenceError = null;
    notifyListeners();
  }

  /// True while the WHO standards are being read.
  bool get isCalculating => _isCalculating;

  void selectPatient(SelectedPatient selection) {
    _selectedPatient = selection;

    // Demographics belong to a specific patient, so a new selection discards
    // whatever was captured for the previous one.
    _capturedProfile = null;
    _capturedNuip = null;
    _trajectory = const [];
    _persistenceError = null;

    notifyListeners();
  }

  void clearPatient() {
    _selectedPatient = null;
    _capturedProfile = null;
    _capturedNuip = null;
    _trajectory = const [];
    _persistenceError = null;

    notifyListeners();
  }

  /// Records demographics and the NUIP supplied for a patient outside the
  /// roster, enabling calculation and subsequent local registration.
  void captureProfile(PatientProfile profile, {required String nuip}) {
    _capturedProfile = profile;
    _capturedNuip = nuip.trim();

    notifyListeners();
  }

  /// Validates the raw text fields and, when they are sound, commits them as
  /// the current result. Returns the validation outcome so the caller can
  /// react without rebuilding.
  MeasurementValidation validateAndCommit({
    required String weightText,
    required String heightText,
    String? headCircumferenceText,
    String? armCircumferenceText,
    String? tricepsSkinfoldText,
    String? subscapularSkinfoldText,
    LengthMeasurementPosition? lengthPosition,
  }) {
    final validation = validate(
      weightText: weightText,
      heightText: heightText,
      headCircumferenceText: headCircumferenceText,
      armCircumferenceText: armCircumferenceText,
      tricepsSkinfoldText: tricepsSkinfoldText,
      subscapularSkinfoldText: subscapularSkinfoldText,
      lengthPosition: lengthPosition,
    );

    _lastValidation = validation;

    if (validation is MeasurementValidationSuccess) {
      _measurements = validation.measurements;
    }

    notifyListeners();

    return validation;
  }

  /// Parses and range-checks the raw text fields without mutating any state,
  /// so the stepper controls can reuse the exact same parsing rules.
  MeasurementValidation validate({
    required String weightText,
    required String heightText,
    String? headCircumferenceText,
    String? armCircumferenceText,
    String? tricepsSkinfoldText,
    String? subscapularSkinfoldText,
    LengthMeasurementPosition? lengthPosition,
  }) {
    final weight = parseMeasurementValue(weightText);

    if (weight == null || weight <= 0) {
      return const MeasurementValidationFailure(
        field: MeasurementField.weight,
        message: 'Ingresa un peso válido.',
      );
    }

    final height = parseMeasurementValue(heightText);

    if (height == null || height <= 0) {
      return const MeasurementValidationFailure(
        field: MeasurementField.height,
        message: 'Ingresa una talla válida.',
      );
    }

    final head = _parseOptionalPositive(
      headCircumferenceText,
      field: MeasurementField.headCircumference,
      errorMessage: 'Ingresa un perímetro cefálico válido.',
    );
    if (head.failure case final failure?) return failure;

    final arm = _parseOptionalPositive(
      armCircumferenceText,
      field: MeasurementField.armCircumference,
      errorMessage: 'Ingresa un perímetro braquial válido.',
    );
    if (arm.failure case final failure?) return failure;

    final triceps = _parseOptionalPositive(
      tricepsSkinfoldText,
      field: MeasurementField.tricepsSkinfold,
      errorMessage: 'Ingresa un pliegue tricipital válido.',
    );
    if (triceps.failure case final failure?) return failure;

    final subscapular = _parseOptionalPositive(
      subscapularSkinfoldText,
      field: MeasurementField.subscapularSkinfold,
      errorMessage: 'Ingresa un pliegue subescapular válido.',
    );
    if (subscapular.failure case final failure?) return failure;

    return MeasurementValidationSuccess(
      Measurements(
        weight: weight,
        height: height,
        headCircumference: head.value,
        armCircumference: arm.value,
        tricepsSkinfold: triceps.value,
        subscapularSkinfold: subscapular.value,
        lengthPosition: lengthPosition,
      ),
    );
  }

  static ({double? value, MeasurementValidationFailure? failure})
  _parseOptionalPositive(
    String? raw, {
    required MeasurementField field,
    required String errorMessage,
  }) {
    if (raw == null || raw.trim().isEmpty) {
      return (value: null, failure: null);
    }

    final parsed = parseMeasurementValue(raw);
    if (parsed == null || parsed <= 0) {
      return (
        value: null,
        failure: MeasurementValidationFailure(
          field: field,
          message: errorMessage,
        ),
      );
    }

    return (value: parsed, failure: null);
  }

  /// Clears the committed result and the last validation, keeping the patient
  /// selection so the next round starts from the same patient.
  void clearResult() {
    _measurements = null;
    _lastValidation = null;
    _result = null;
    _trajectory = const [];
    _persistenceError = null;
    notifyListeners();
  }

  /// Bumped whenever [startNewMeasurement] begins a fresh round, so the input
  /// widgets can tell a reset from any other state change and drop the previous
  /// round's text without the view model owning their controllers.
  int _measurementGeneration = 0;

  /// The generation of the measurement inputs, read by the form to notice that
  /// a new round was started.
  int get measurementGeneration => _measurementGeneration;

  /// Starts a new round for the same patient: the committed measurements and the
  /// result go, the patient selection and any captured profile stay, so the next
  /// reading can be taken for the same child or after choosing another one.
  ///
  /// Nothing stored is touched: the roster and the history are not the round's
  /// to own.
  void startNewMeasurement() {
    _measurements = null;
    _lastValidation = null;
    _result = null;
    _trajectory = const [];
    _persistenceError = null;
    _measurementGeneration++;
    notifyListeners();
  }

  /// Reads the WHO standards for the committed measurements and the current
  /// profile, and publishes the percentiles on success.
  ///
  /// A missing standard is reported as a failure with its own message instead of
  /// leaving the previous result in place, so a stale percentile can never be
  /// read as the answer for the current measurements.
  Future<GrowthCalculation> calculatePercentiles() async {
    final measurements = _measurements;

    if (measurements == null) {
      return const GrowthCalculationFailure(
        'No hay mediciones validadas para calcular.',
      );
    }

    final currentProfile = profile;

    if (currentProfile == null) {
      return const GrowthCalculationFailure(
        'Falta la edad y el sexo del paciente.',
      );
    }

    _isCalculating = true;
    notifyListeners();

    try {
      final result = await _calculator.calculate(
        measurements: measurements,
        profile: currentProfile,
      );

      _result = result;

      await _persistRound(measurements: measurements, result: result);

      return GrowthCalculationSuccess(result);
    } on WhoStandardsException catch (error, stackTrace) {
      // An age outside the published coverage is a clinical fact about the
      // child, not a bug: it is surfaced verbatim so the professional can see
      // which indicator, sex and range were involved.
      logger.e(
        'WHO standards lookup failed: $error',
        error: error,
        stackTrace: stackTrace,
      );

      _result = null;

      return GrowthCalculationFailure(error.message);
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to calculate WHO percentiles: $error',
        error: error,
        stackTrace: stackTrace,
      );

      _result = null;

      return const GrowthCalculationFailure(
        'No se pudieron calcular los percentiles con estos datos.',
      );
    } finally {
      _isCalculating = false;
      notifyListeners();
    }
  }

  /// Opens a round that was already saved, so the history can show its result
  /// and the chart can draw the patient's trajectory around it.
  ///
  /// The result is read as it was stored: opening a past round never re-scores
  /// it against current standards, because a saved percentile is a record of
  /// what was reported to the family.
  Future<void> openRecord({
    required Patient patient,
    required MeasurementRecord record,
  }) async {
    _selectedPatient = SelectedPatientByInstance(patient);
    _capturedProfile = null;
    _measurements = record.measurements;
    _lastValidation = null;
    _result = record.result;
    _persistenceError = null;

    notifyListeners();

    await _loadTrajectory(patient.id);
  }

  /// Saves the round and refreshes the trajectory when a store is wired.
  ///
  /// A failure is reported through [persistenceError] rather than thrown: the
  /// percentiles are a valid answer even when the device could not keep them,
  /// and hiding them would punish the professional for a storage fault.
  Future<void> _persistRound({
    required Measurements measurements,
    required GrowthResult result,
  }) async {
    final repository = measurementRepository;

    if (repository == null) return;

    _persistenceError = null;

    try {
      final owner = await _patientForPersistence(result);

      if (owner == null) {
        _persistenceError =
            'La medición se calculó, pero no se pudo asociar a un paciente '
            'para guardarla en el historial.';

        return;
      }

      await repository.save(
        patientId: owner.id,
        measurements: measurements,
        result: result,
      );

      _trajectory = _pointsOf(await repository.getForPatient(owner.id));
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to persist the measurement round: $error',
        error: error,
        stackTrace: stackTrace,
      );

      _persistenceError =
          'La medición se calculó, pero no se pudo guardar en el historial.';
    }
  }

  /// The patient the round belongs to: the resolved record, or one registered
  /// from the profile the professional just confirmed.
  ///
  /// A patient typed into the autocomplete becomes a real record on their first
  /// round, so FR-003 holds - every measurement belongs to exactly one patient -
  /// instead of a round existing only in the session.
  Future<Patient?> _patientForPersistence(GrowthResult result) async {
    final resolved = patient;

    if (resolved != null) return resolved;

    final repository = patientRepository;
    final name = patientLabel?.trim();

    if (repository == null || name == null || name.isEmpty) return null;

    final created = await repository.createPatient(
      fullName: name,
      nuip: _capturedNuip ?? '',
      birthDate: result.profile.birthDate,
      sex: result.profile.sex,
    );

    _selectedPatient = SelectedPatientByInstance(created);
    _capturedProfile = null;

    return created;
  }

  Future<void> _loadTrajectory(int patientId) async {
    final repository = measurementRepository;

    if (repository == null) {
      _trajectory = const [];
      notifyListeners();

      return;
    }

    try {
      _trajectory = _pointsOf(await repository.getForPatient(patientId));
    } on Object catch (error, stackTrace) {
      _trajectory = const [];
      logger.e(
        'Failed to read the patient trajectory: $error',
        error: error,
        stackTrace: stackTrace,
      );
    }

    notifyListeners();
  }

  static List<GrowthPoint> _pointsOf(List<MeasurementRecord> records) {
    return [for (final record in records) ...record.result.points];
  }

  /// The demographics a roster record states, or null when its birth date
  /// cannot produce them - a record with a future birth date has no usable age,
  /// and asking for one is better than reporting a negative age.
  PatientProfile? _profileFromBirthDate(Patient registered) {
    try {
      return PatientProfile(
        sex: registered.sex,
        birthDate: registered.birthDate,
        measurementDate: clock(),
      );
    } on ArgumentError catch (error) {
      logger.w(
        'Ignoring an unusable birth date (${registered.birthDate}): $error',
        error: error,
      );

      return null;
    }
  }

  /// Accepts a decimal number written with either a dot or a comma, which is
  /// what a Spanish keyboard produces. Returns null for blank or malformed
  /// input rather than guessing a default.
  static double? parseMeasurementValue(String? raw) {
    if (raw == null) return null;

    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    return double.tryParse(trimmed.replaceAll(',', '.'));
  }
}
