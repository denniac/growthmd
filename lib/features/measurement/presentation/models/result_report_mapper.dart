import 'package:growthmd/features/measurement/application/result_report.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';
import 'package:growthmd/features/measurement/presentation/models/z_score_reference_band.dart';

/// Builds a [ResultReport] from a calculated or reopened measurement round.
///
/// Reuses [GrowthResultPresentation], [exactAgeLabel], [whoCoverageLabel], and
/// [ZScoreReferenceBand] so the PDF and QR output never disagree with what the
/// professional sees on `RESULTADOS`.
abstract final class ResultReportMapper {
  static const String _whoReferenceSummary =
      'Estándares de Crecimiento Infantil OMS (2006), 0–60 meses';

  static ResultReport fromRound({
    required GrowthResult result,
    required String patientName,
    Measurements? measurements,
    String? patientNuip,
    String? professionalName,
    String? professionalSubtitle,
  }) {
    final profile = result.profile;
    final ageDays = profile.age.days;
    final normalizedName = patientName.trim().isEmpty
        ? 'Paciente Anónimo'
        : patientName.trim();
    final normalizedNuip = _normalizeOptional(patientNuip);
    final normalizedProfessionalName = _normalizeOptional(professionalName);
    final normalizedProfessionalSubtitle = _normalizeOptional(
      professionalSubtitle,
    );

    final sexLabel = profile.sex.label;
    final birthDateLabel = _formatDate(profile.birthDate);
    final measurementDateLabel = _formatDateTime(profile.measurementDate);
    final compactDateLabel = _formatDate(profile.measurementDate);
    final ageLabel = exactAgeLabel(
      birthDate: profile.birthDate,
      measurementDate: profile.measurementDate,
    );
    final coverageLabel = whoCoverageLabel();

    final postureLabel = _postureLabel(measurements?.lengthPosition);
    final postureAdjustmentNote = _postureAdjustmentNote(
      position: measurements?.lengthPosition,
      ageDays: ageDays,
    );

    final recordedMeasurements = _buildRecordedMeasurements(
      measurements: measurements,
      points: result.points,
      ageDays: ageDays,
    );

    final presentations = GrowthResultPresentation.fromResult(result);
    final indicators = [
      for (final card in presentations)
        ResultReportIndicator(
          indicator: card.indicator,
          indicatorLabel: card.indicatorLabel,
          valueLabel: card.valueLabel,
          unitLabel: card.unitLabel,
          percentileLabel: card.percentileLabel,
          zScoreLabel: card.zScoreLabel,
          status: card.status,
          statusLabel: _statusBadgeLabel(card.status),
          referenceLabel: _referenceFor(card.indicator, ageDays: ageDays),
        ),
    ];

    final zScoreBands = [
      for (final band in ZScoreReferenceBand.all)
        ResultReportZScoreBand(
          rangeLabel: band.rangeLabel,
          label: band.label,
          status: band.status,
        ),
    ];

    final suggestedFileName = _buildFileName(
      patientName: normalizedName,
      measurementDate: profile.measurementDate,
    );

    final qrPayload = _buildQrPayload(
      patientName: normalizedName,
      nuip: normalizedNuip,
      sexLabel: sexLabel,
      ageLabel: ageLabel,
      dateLabel: compactDateLabel,
      postureLabel: postureLabel,
      postureAdjustmentNote: postureAdjustmentNote,
      indicators: indicators,
      coverageLabel: coverageLabel,
      professionalName: normalizedProfessionalName,
      professionalSubtitle: normalizedProfessionalSubtitle,
    );

    return ResultReport(
      patientName: normalizedName,
      nuip: normalizedNuip,
      sexLabel: sexLabel,
      birthDateLabel: birthDateLabel,
      measurementDateLabel: measurementDateLabel,
      ageLabel: ageLabel,
      ageDays: ageDays,
      whoCoverageLabel: coverageLabel,
      whoReferenceSummary: _whoReferenceSummary,
      postureLabel: postureLabel,
      postureAdjustmentNote: postureAdjustmentNote,
      recordedMeasurements: List.unmodifiable(recordedMeasurements),
      indicators: List.unmodifiable(indicators),
      zScoreBands: List.unmodifiable(zScoreBands),
      suggestedFileName: suggestedFileName,
      qrPayload: qrPayload,
      professionalName: normalizedProfessionalName,
      professionalSubtitle: normalizedProfessionalSubtitle,
    );
  }

  static String? _normalizeOptional(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  static String _formatDateTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${_formatDate(date)} $hour:$minute';
  }

  static String? _postureLabel(LengthMeasurementPosition? position) =>
      switch (position) {
        LengthMeasurementPosition.recumbent => 'Acostado',
        LengthMeasurementPosition.standing => 'De pie',
        null => null,
      };

  static String? _postureAdjustmentNote({
    required LengthMeasurementPosition? position,
    required int ageDays,
  }) {
    if (position == null) return null;

    if (ageDays < GrowthCalculator.recumbentCutoffDays &&
        position == LengthMeasurementPosition.standing) {
      return 'Ajuste OMS aplicado: +0.7 cm (talla de pie en < 2 años)';
    }

    if (ageDays >= GrowthCalculator.recumbentCutoffDays &&
        position == LengthMeasurementPosition.recumbent) {
      return 'Ajuste OMS aplicado: −0.7 cm (longitud acostado en ≥ 2 años)';
    }

    return null;
  }

  static List<ResultReportMeasurement> _buildRecordedMeasurements({
    required Measurements? measurements,
    required List<GrowthPoint> points,
    required int ageDays,
  }) {
    final heightLabel = ageDays < GrowthCalculator.recumbentCutoffDays
        ? 'Longitud'
        : 'Talla';

    if (measurements != null) {
      return [
        ResultReportMeasurement(
          label: 'Peso',
          valueLabel: '${_formatNumber(measurements.weight)} kg',
        ),
        ResultReportMeasurement(
          label: heightLabel,
          valueLabel: '${_formatNumber(measurements.height)} cm',
        ),
        if (measurements.headCircumference case final head?)
          ResultReportMeasurement(
            label: 'Perímetro cefálico',
            valueLabel: '${_formatNumber(head)} cm',
          ),
        if (measurements.armCircumference case final arm?)
          ResultReportMeasurement(
            label: 'Perímetro brazal',
            valueLabel: '${_formatNumber(arm)} cm',
          ),
        if (measurements.tricepsSkinfold case final triceps?)
          ResultReportMeasurement(
            label: 'Pliegue tríceps',
            valueLabel: '${_formatNumber(triceps)} mm',
          ),
        if (measurements.subscapularSkinfold case final subscapular?)
          ResultReportMeasurement(
            label: 'Pliegue subescapular',
            valueLabel: '${_formatNumber(subscapular)} mm',
          ),
      ];
    }

    // Fallback when a report is built from a GrowthResult without raw inputs.
    final byIndicator = {for (final point in points) point.indicator: point};

    return [
      if (byIndicator[GrowthIndicator.weightForAge] case final weight?)
        ResultReportMeasurement(
          label: 'Peso',
          valueLabel: '${_formatNumber(weight.value)} kg',
        ),
      if (byIndicator[GrowthIndicator.lengthForAge] case final length?)
        ResultReportMeasurement(
          label: heightLabel,
          valueLabel: '${_formatNumber(length.value)} cm',
        ),
      if (byIndicator[GrowthIndicator.headCircumferenceForAge] case final head?)
        ResultReportMeasurement(
          label: 'Perímetro cefálico',
          valueLabel: '${_formatNumber(head.value)} cm',
        ),
      if (byIndicator[GrowthIndicator.armCircumferenceForAge] case final arm?)
        ResultReportMeasurement(
          label: 'Perímetro brazal',
          valueLabel: '${_formatNumber(arm.value)} cm',
        ),
      if (byIndicator[GrowthIndicator.tricepsSkinfoldForAge]
          case final triceps?)
        ResultReportMeasurement(
          label: 'Pliegue tríceps',
          valueLabel: '${_formatNumber(triceps.value)} mm',
        ),
      if (byIndicator[GrowthIndicator.subscapularSkinfoldForAge]
          case final subscapular?)
        ResultReportMeasurement(
          label: 'Pliegue subescapular',
          valueLabel: '${_formatNumber(subscapular.value)} mm',
        ),
    ];
  }

  static String _formatNumber(double value) {
    final fixed = value.toStringAsFixed(1);
    if (!fixed.contains('.')) return fixed;
    return fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  static String _statusBadgeLabel(GrowthStatus status) => switch (status) {
    GrowthStatus.normal => 'NORMAL',
    GrowthStatus.watch => 'VIGILAR',
    GrowthStatus.alert => 'ALERTA',
  };

  static String _referenceFor(
    GrowthIndicator indicator, {
    required int ageDays,
  }) => switch (indicator) {
    GrowthIndicator.weightForAge => 'OMS 2006 · Peso/Edad 0–60 meses',
    GrowthIndicator.lengthForAge =>
      ageDays < GrowthCalculator.recumbentCutoffDays
          ? 'OMS 2006 · Longitud/Edad 0–24 meses'
          : 'OMS 2006 · Estatura/Edad 24–60 meses',
    GrowthIndicator.weightForLength => 'OMS 2006 · Peso/Longitud (45–110 cm)',
    GrowthIndicator.weightForHeight => 'OMS 2006 · Peso/Estatura (65–120 cm)',
    GrowthIndicator.bmiForAge => 'OMS 2006 · IMC/Edad 0–60 meses',
    GrowthIndicator.headCircumferenceForAge =>
      'OMS 2006 · Perímetro cefálico 0–60 meses',
    GrowthIndicator.armCircumferenceForAge =>
      'OMS 2006 · Perímetro brazal 3–60 meses',
    GrowthIndicator.tricepsSkinfoldForAge =>
      'OMS 2006 · Pliegue tríceps 3–60 meses',
    GrowthIndicator.subscapularSkinfoldForAge =>
      'OMS 2006 · Pliegue subescapular 3–60 meses',
  };

  static String _buildFileName({
    required String patientName,
    required DateTime measurementDate,
  }) {
    final slug = _sanitizeAsciiSlug(patientName);
    final y = measurementDate.year.toString().padLeft(4, '0');
    final m = measurementDate.month.toString().padLeft(2, '0');
    final d = measurementDate.day.toString().padLeft(2, '0');
    return 'growthmd_${slug}_$y-$m-$d.pdf';
  }

  static String _sanitizeAsciiSlug(String input) {
    const replacements = {
      'á': 'a',
      'à': 'a',
      'ä': 'a',
      'â': 'a',
      'é': 'e',
      'è': 'e',
      'ë': 'e',
      'ê': 'e',
      'í': 'i',
      'ì': 'i',
      'ï': 'i',
      'î': 'i',
      'ó': 'o',
      'ò': 'o',
      'ö': 'o',
      'ô': 'o',
      'ú': 'u',
      'ù': 'u',
      'ü': 'u',
      'û': 'u',
      'ñ': 'n',
    };

    final buffer = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(replacements[ch] ?? ch);
    }

    final cleaned = buffer
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    return cleaned.isEmpty ? 'paciente' : cleaned;
  }

  static String _buildQrPayload({
    required String patientName,
    required String? nuip,
    required String sexLabel,
    required String ageLabel,
    required String dateLabel,
    required String? postureLabel,
    required String? postureAdjustmentNote,
    required List<ResultReportIndicator> indicators,
    required String coverageLabel,
    required String? professionalName,
    required String? professionalSubtitle,
  }) {
    final professionalLine = professionalName == null
        ? null
        : professionalSubtitle == null
        ? 'Profesional: $professionalName'
        : 'Profesional: $professionalName ($professionalSubtitle)';

    final lines = <String>[
      'GrowthMD · Reporte OMS (0–5 años)',
      'Paciente: $patientName',
      if (nuip != null) 'NUIP: $nuip',
      'Sexo: $sexLabel | Edad: $ageLabel',
      'Fecha: $dateLabel',
      if (postureLabel != null)
        postureAdjustmentNote == null
            ? 'Postura: $postureLabel'
            : 'Postura: $postureLabel ($postureAdjustmentNote)',
      '---',
      for (final item in indicators)
        '${item.indicatorLabel}: ${item.valueLabel} ${item.unitLabel} | '
            '${item.percentileLabel} | Z ${item.zScoreLabel} | '
            '${item.statusLabel}',
      '---',
      ?professionalLine,
      'Ref: Estándares OMS (2006), $coverageLabel. Solo lectura.',
    ];

    return lines.join('\n');
  }
}
