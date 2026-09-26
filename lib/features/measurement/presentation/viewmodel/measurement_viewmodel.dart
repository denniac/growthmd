import 'package:flutter/foundation.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Which measurement input a validation failure points at, so the view can
/// move focus to the offending field.
enum MeasurementField { weight, height, headCircumference }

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

/// Session state for a single measurement round trip: the patient the
/// measurements belong to, the validated result, and the patient selection in
/// progress.
///
/// This replaces passing `patient` and `measurements` down through the
/// navigation shell, which meant the results tab silently lost them whenever
/// it was reached by tapping the tab rather than by calculating.
class MeasurementViewModel extends ChangeNotifier {
  SelectedPatient? _selectedPatient;
  Measurements? _measurements;
  MeasurementValidation? _lastValidation;

  /// The patient resolved from the roster, if any. A free-text name that was
  /// never matched does not produce one.
  Patient? get patient => _selectedPatient is SelectedPatientByInstance
      ? (_selectedPatient! as SelectedPatientByInstance).patient
      : null;

  /// The label to show for the current patient selection, whether resolved or
  /// still unconfirmed.
  String? get patientLabel => _selectedPatient?.label;

  Measurements? get measurements => _measurements;

  MeasurementValidation? get lastValidation => _lastValidation;

  /// True once a valid round has been committed; drives the results tab
  /// between the empty state and the result.
  bool get hasResult => _measurements != null;

  void selectPatient(SelectedPatient selection) {
    _selectedPatient = selection;
    notifyListeners();
  }

  void clearPatient() {
    _selectedPatient = null;
    notifyListeners();
  }

  /// Validates the raw text fields and, when they are sound, commits them as
  /// the current result. Returns the validation outcome so the caller can
  /// react without rebuilding.
  MeasurementValidation validateAndCommit({
    required String weightText,
    required String heightText,
    String? headCircumferenceText,
  }) {
    final validation = validate(
      weightText: weightText,
      heightText: heightText,
      headCircumferenceText: headCircumferenceText,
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

    return MeasurementValidationSuccess(
      Measurements(
        weight: weight,
        height: height,
        headCircumference: parseMeasurementValue(headCircumferenceText),
      ),
    );
  }

  /// Clears the committed result and the last validation, keeping the patient
  /// selection so the next round starts from the same patient.
  void clearResult() {
    _measurements = null;
    _lastValidation = null;
    notifyListeners();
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
