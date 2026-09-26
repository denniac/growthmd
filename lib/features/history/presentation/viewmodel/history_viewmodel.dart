import 'package:flutter/foundation.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/consultation/application/consultation_repository.dart';
import 'package:growthmd/features/consultation/domain/consultation.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:intl/intl.dart';

/// A consultation flattened for display.
///
/// The view model maps the domain entity into this shape instead of building
/// widgets: the previous version returned a list of `RecentConsultationCard`,
/// which made the view model untestable without a widget tree and forced it to
/// depend on the presentation layer. Formatting a date is presentation work and
/// belongs here; colours and layout do not.
class ConsultationRow {
  const ConsultationRow({
    required this.patientName,
    required this.consultationDate,
    required this.age,
    required this.weight,
    required this.sex,
    required this.status,
  });

  factory ConsultationRow.fromConsultation(Consultation consultation) {
    return ConsultationRow(
      patientName: consultation.patient.fullName,
      consultationDate: _dateFormat.format(consultation.consultationDate),
      age: consultation.age,
      weight: consultation.weight,
      sex: consultation.patient.sex,
      status: consultation.status,
    );
  }

  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd HH:mm');

  final String patientName;
  final String consultationDate;
  final String age;
  final String weight;
  final Sex sex;
  final PatientConsultationStatus status;
}

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel(this._consultationRepository);

  final ConsultationRepository _consultationRepository;

  static const int _recentLimit = 10;

  List<ConsultationRow> _rows = const [];
  bool _isLoading = false;
  Object? _error;

  List<ConsultationRow> get rows => _rows;

  bool get isLoading => _isLoading;

  Object? get error => _error;

  Future<void> loadRecentConsultations({bool force = false}) async {
    if (_isLoading) return;
    if (!force && _rows.isNotEmpty) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final consultations = await _consultationRepository
          .getRecentConsultations(_recentLimit);

      _rows = consultations.map(ConsultationRow.fromConsultation).toList();
    } on Object catch (error, stackTrace) {
      _error = error;
      _rows = const [];
      logger.e(
        'Failed to load recent consultations: $error',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
