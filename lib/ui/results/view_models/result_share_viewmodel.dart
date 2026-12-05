import 'package:flutter/foundation.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/measurement/application/result_report.dart';
import 'package:growthmd/features/measurement/application/result_share_service.dart';

/// Coordinates offline PDF generation and device sharing for a [ResultReport].
class ResultShareViewModel extends ChangeNotifier {
  ResultShareViewModel(this._pdfGenerator, this._shareChannel);

  final ResultPdfGenerator _pdfGenerator;
  final ResultShareChannel _shareChannel;

  bool _isGenerating = false;
  ResultShareOutcome? _lastOutcome;
  String? _errorMessage;

  bool get isGenerating => _isGenerating;

  ResultShareOutcome? get lastOutcome => _lastOutcome;

  String? get errorMessage => _errorMessage;

  void clearFeedback() {
    if (_lastOutcome == null && _errorMessage == null) return;
    _lastOutcome = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<ResultShareOutcome> sharePdf(ResultReport report) async {
    if (_isGenerating) {
      return _lastOutcome ??
          const ResultShareFailure('Ya se está generando el reporte PDF.');
    }

    _isGenerating = true;
    _lastOutcome = null;
    _errorMessage = null;
    notifyListeners();

    try {
      final bytes = await _pdfGenerator.generate(report);
      final outcome = await _shareChannel.sharePdf(
        bytes: bytes,
        fileName: report.suggestedFileName,
        subject: 'Reporte de crecimiento — ${report.patientName}',
        text: 'Reporte OMS de solo lectura para ${report.patientName}.',
      );

      _lastOutcome = outcome;
      if (outcome is ResultShareFailure) {
        _errorMessage = outcome.message;
      }
      return outcome;
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to generate PDF report: $error',
        error: error,
        stackTrace: stackTrace,
      );
      const failure = ResultShareFailure('No se pudo generar el reporte PDF.');
      _lastOutcome = failure;
      _errorMessage = failure.message;
      return failure;
    } finally {
      _isGenerating = false;
      notifyListeners();
    }
  }
}
