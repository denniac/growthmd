import 'package:flutter/foundation.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/history/presentation/models/measurement_history_row.dart';
import 'package:growthmd/features/measurement/application/measurement_repository.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// The saved measurement rounds, newest first.
///
/// The history is read from the measurements the app persisted, not from a
/// generated consultation list: a round appears here because the professional
/// measured it, and opening one restores the result that was reported then.
class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel(this._measurementRepository, this._patientRepository);

  final MeasurementRepository _measurementRepository;

  final PatientRepository _patientRepository;

  List<MeasurementHistoryRow> _rows = const [];
  bool _isLoading = false;
  Object? _error;

  List<MeasurementHistoryRow> get rows => _rows;

  bool get isLoading => _isLoading;

  Object? get error => _error;

  Future<void> loadMeasurements({bool force = false}) async {
    if (_isLoading) return;
    if (!force && _rows.isNotEmpty) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final records = await _measurementRepository.getAll();
      final patients = await _patientRepository.getPatients();
      final byId = <int, Patient>{
        for (final patient in patients) patient.id: patient,
      };

      _rows = [
        for (final record in records)
          MeasurementHistoryRow.fromRecord(
            record: record,
            patient: byId[record.patientId],
          ),
      ];
    } on Object catch (error, stackTrace) {
      _error = error;
      _rows = const [];
      logger.e(
        'Failed to load the measurement history: $error',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
