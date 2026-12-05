import 'package:flutter/foundation.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Holds the local patient roster used by the patient autocomplete.
///
/// Loading is exposed as explicit state rather than a bare list so the view
/// can distinguish "still loading" from "loaded but empty" - an empty roster
/// and a failed load are different situations for the user.
class PatientViewModel extends ChangeNotifier {
  PatientViewModel(this._repository);

  final PatientRepository _repository;

  List<Patient> _patients = const [];
  bool _isLoading = false;
  Object? _error;

  List<Patient> get patients => _patients;

  bool get isLoading => _isLoading;

  Object? get error => _error;

  /// Loads the roster once. Repeated calls while a load is in flight, or after
  /// a load succeeded, are no-ops so a rebuild cannot restart the work.
  Future<void> loadPatients({bool force = false}) async {
    if (_isLoading) return;
    if (!force && _patients.isNotEmpty) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _patients = await _repository.getPatients();
    } on Object catch (error, stackTrace) {
      _error = error;
      _patients = const [];
      logger.e(
        'Failed to load the patient roster: $error',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Registers a new patient and adds it to the loaded roster.
  ///
  /// The repository is the one that assigns the identifier and persists the
  /// record; the view model only mirrors the result so the autocomplete offers
  /// the new patient immediately.
  Future<Patient> createPatient({
    required String fullName,
    required String nuip,
    required DateTime birthDate,
    required Sex sex,
  }) async {
    final patient = await _repository.createPatient(
      fullName: fullName,
      nuip: nuip,
      birthDate: birthDate,
      sex: sex,
    );

    _patients = [..._patients, patient];
    _error = null;
    notifyListeners();

    return patient;
  }

  /// Filters the roster against a free-text query. An empty query matches
  /// everything, so the autocomplete can offer the full list on focus.
  List<Patient> search(String query) {
    final normalized = query.trim().toLowerCase();

    if (normalized.isEmpty) return _patients;

    return _patients
        .where(
          (patient) =>
              patient.fullName.toLowerCase().contains(normalized) ||
              patient.nuip.contains(normalized) ||
              patient.id.toString().contains(normalized),
        )
        .toList();
  }
}
