import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';

/// Immutable, formatted snapshot of a measurement round for read-only export
/// (PDF and offline QR summary).
///
/// Pure Dart DTOs live in the application layer so neither the PDF adapter nor
/// the presentation mapper has to reach into the other.
final class ResultReport {
  const ResultReport({
    required this.patientName,
    required this.nuip,
    required this.sexLabel,
    required this.birthDateLabel,
    required this.measurementDateLabel,
    required this.ageLabel,
    required this.ageDays,
    required this.whoCoverageLabel,
    required this.whoReferenceSummary,
    required this.postureLabel,
    required this.postureAdjustmentNote,
    required this.recordedMeasurements,
    required this.indicators,
    required this.zScoreBands,
    required this.suggestedFileName,
    required this.qrPayload,
    this.professionalName,
    this.professionalSubtitle,
  });

  final String patientName;
  final String? nuip;
  final String sexLabel;
  final String birthDateLabel;
  final String measurementDateLabel;
  final String ageLabel;
  final int ageDays;
  final String whoCoverageLabel;
  final String whoReferenceSummary;
  final String? postureLabel;
  final String? postureAdjustmentNote;
  final List<ResultReportMeasurement> recordedMeasurements;
  final List<ResultReportIndicator> indicators;
  final List<ResultReportZScoreBand> zScoreBands;
  final String suggestedFileName;
  final String qrPayload;
  final String? professionalName;
  final String? professionalSubtitle;
}

/// One raw measurement captured during the consultation.
final class ResultReportMeasurement {
  const ResultReportMeasurement({
    required this.label,
    required this.valueLabel,
  });

  final String label;
  final String valueLabel;
}

/// One scored WHO indicator formatted for the PDF report.
final class ResultReportIndicator {
  const ResultReportIndicator({
    required this.indicator,
    required this.indicatorLabel,
    required this.valueLabel,
    required this.unitLabel,
    required this.percentileLabel,
    required this.zScoreLabel,
    required this.status,
    required this.statusLabel,
    required this.referenceLabel,
  });

  final GrowthIndicator indicator;
  final String indicatorLabel;
  final String valueLabel;
  final String unitLabel;
  final String percentileLabel;
  final String zScoreLabel;
  final GrowthStatus status;
  final String statusLabel;
  final String referenceLabel;
}

/// One interval of the static WHO z-score reference key.
final class ResultReportZScoreBand {
  const ResultReportZScoreBand({
    required this.rangeLabel,
    required this.label,
    required this.status,
  });

  final String rangeLabel;
  final String label;
  final GrowthStatus status;
}
