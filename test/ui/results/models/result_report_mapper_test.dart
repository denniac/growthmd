import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/domain/models/growth_indicator.dart';
import 'package:growthmd/domain/models/growth_point.dart';
import 'package:growthmd/domain/models/growth_result.dart';
import 'package:growthmd/domain/models/growth_status.dart';
import 'package:growthmd/domain/models/measurements.dart';
import 'package:growthmd/domain/models/patient_profile.dart';
import 'package:growthmd/ui/results/models/report_qr_codec.dart';
import 'package:growthmd/ui/results/models/result_report_mapper.dart';
import 'package:growthmd/domain/models/patient.dart';

void main() {
  group('ResultReportMapper', () {
    test(
      'maps a round in clinical order with formatting, references, and QR',
      () {
        final result = GrowthResult(
          profile: PatientProfile(
            sex: Sex.female,
            birthDate: DateTime.utc(2024, 7, 1),
            measurementDate: DateTime.utc(2025, 1, 1, 9, 5),
          ),
          points: const [
            GrowthPoint(
              indicator: GrowthIndicator.bmiForAge,
              sex: Sex.female,
              value: 16.00,
              referencePosition: 6,
              l: 1,
              m: 16,
              s: 0.1,
              zScore: 0,
              percentile: 50,
            ),
            GrowthPoint(
              indicator: GrowthIndicator.weightForAge,
              sex: Sex.female,
              value: 7.50,
              referencePosition: 6,
              l: 1,
              m: 7.3,
              s: 0.1,
              zScore: -2.4,
              percentile: 0.82,
            ),
            GrowthPoint(
              indicator: GrowthIndicator.lengthForAge,
              sex: Sex.female,
              value: 67.0,
              referencePosition: 6,
              l: 1,
              m: 66,
              s: 0.04,
              zScore: 1.25,
              percentile: 89.4,
            ),
            GrowthPoint(
              indicator: GrowthIndicator.weightForLength,
              sex: Sex.female,
              value: 7.5,
              referencePosition: 67,
              l: 1,
              m: 7.5,
              s: 0.1,
              zScore: 0.39,
              percentile: 65.2,
            ),
          ],
        );

        final report = ResultReportMapper.fromRound(
          result: result,
          patientName: 'María José Ñáñez',
          professionalName: ' Dra. Camila Torres ',
          professionalSubtitle: ' Pediatría · RM 12345 ',
          measurements: const Measurements(
            weight: 7.5,
            height: 67.0,
            headCircumference: 43.0,
            lengthPosition: LengthMeasurementPosition.recumbent,
          ),
        );

        expect(report.patientName, 'María José Ñáñez');
        expect(report.professionalName, 'Dra. Camila Torres');
        expect(report.professionalSubtitle, 'Pediatría · RM 12345');
        expect(report.sexLabel, 'Femenino');
        expect(report.birthDateLabel, '01/07/2024');
        expect(report.measurementDateLabel, '01/01/2025 09:05');
        expect(report.ageLabel, '6 meses');
        expect(report.whoCoverageLabel, '0–5 años');
        expect(
          report.whoReferenceSummary,
          'Estándares de Crecimiento Infantil OMS (2006), 0–5 años',
        );
        expect(report.postureLabel, 'Acostado');
        expect(report.postureAdjustmentNote, isNull);
        expect(
          report.suggestedFileName,
          'growthmd_maria_jose_nanez_2025-01-01.pdf',
        );

        expect(
          report.recordedMeasurements.map((m) => '${m.label}: ${m.valueLabel}'),
          ['Peso: 7.5 kg', 'Longitud: 67 cm', 'Perímetro cefálico: 43 cm'],
        );

        expect(report.indicators.map((i) => i.indicator), [
          GrowthIndicator.weightForAge,
          GrowthIndicator.lengthForAge,
          GrowthIndicator.weightForLength,
          GrowthIndicator.bmiForAge,
        ]);

        final weightRow = report.indicators[0];
        expect(weightRow.valueLabel, '7.5');
        expect(weightRow.unitLabel, 'kg');
        expect(weightRow.percentileLabel, 'P<1');
        expect(weightRow.zScoreLabel, '−2.40');
        expect(weightRow.status, GrowthStatus.alert);
        expect(weightRow.statusLabel, 'ALERTA');
        expect(weightRow.referenceLabel, 'OMS 2006 · Peso/Edad 0–5 años');

        final lengthRow = report.indicators[1];
        expect(lengthRow.status, GrowthStatus.normal);
        expect(lengthRow.referenceLabel, 'OMS 2006 · Longitud/Edad 0–2 años');

        final bmiRow = report.indicators[3];
        expect(bmiRow.valueLabel, '16');
        expect(bmiRow.unitLabel, 'kg/m²');

        expect(report.zScoreBands, hasLength(5));

        expect(
          report.qrPayload,
          startsWith('https://denniac.github.io/growthmd/#z1.'),
        );

        final decodedQr = ReportQrCodec.decode(report.qrPayload);
        expect(decodedQr.patientName, 'María José Ñáñez');
        expect(decodedQr.sexCode, 'F');
        expect(decodedQr.birthDateLabel, '01/07/2024');
        expect(decodedQr.measurementDateLabel, '01/01/2025 09:05');
        expect(decodedQr.ageLabel, '6 meses');
        expect(decodedQr.ageDays, 184);
        expect(decodedQr.postureCode, 'R');
        expect(decodedQr.postureAdjustmentCode, isNull);
        expect(decodedQr.professionalName, 'Dra. Camila Torres');
        expect(decodedQr.professionalSubtitle, 'Pediatría · RM 12345');
        expect(decodedQr.indicators.first.indicatorCode, 'wfa');
        expect(decodedQr.indicators.first.valueLabel, '7.5');
        expect(decodedQr.indicators.first.percentileLabel, 'P<1');
        expect(decodedQr.indicators.first.zScoreLabel, '−2.40');
        expect(decodedQr.indicators.first.statusCode, 2);
      },
    );

    test('includes standing/recumbent adjustment notes', () {
      final result = GrowthResult(
        profile: PatientProfile(
          sex: Sex.male,
          birthDate: DateTime.utc(2022, 1, 1),
          measurementDate: DateTime.utc(2025, 1, 1),
        ),
        points: const [
          GrowthPoint(
            indicator: GrowthIndicator.lengthForAge,
            sex: Sex.male,
            value: 95.3,
            referencePosition: 36,
            l: 1,
            m: 96,
            s: 0.04,
            zScore: -0.18,
            percentile: 42.9,
          ),
          GrowthPoint(
            indicator: GrowthIndicator.weightForHeight,
            sex: Sex.male,
            value: 14.2,
            referencePosition: 95.3,
            l: 1,
            m: 14.2,
            s: 0.08,
            zScore: 0,
            percentile: 50,
          ),
        ],
      );

      final report = ResultReportMapper.fromRound(
        result: result,
        patientName: 'Lucas',
        measurements: const Measurements(
          weight: 14.2,
          height: 96.0,
          lengthPosition: LengthMeasurementPosition.recumbent,
        ),
      );

      expect(report.professionalName, isNull);
      expect(report.postureLabel, 'Acostado');
      expect(
        report.postureAdjustmentNote,
        'Ajuste OMS aplicado: −0.7 cm (longitud acostado en ≥ 2 años)',
      );
      expect(
        report.indicators.first.referenceLabel,
        'OMS 2006 · Estatura/Edad 2–5 años',
      );
      expect(
        report.indicators.last.referenceLabel,
        'OMS 2006 · Peso/Estatura (65–120 cm)',
      );
      expect(report.recordedMeasurements.last.label, 'Talla');
      final decodedQr = ReportQrCodec.decode(report.qrPayload);
      expect(decodedQr.professionalName, isNull);
      expect(decodedQr.postureCode, 'R');
      expect(decodedQr.postureAdjustmentCode, -1);
    });

    test('uses unified year ranges for all age-based indicators', () {
      final result = GrowthResult(
        profile: PatientProfile(
          sex: Sex.female,
          birthDate: DateTime.utc(2022, 1, 1),
          measurementDate: DateTime.utc(2025, 1, 1),
        ),
        points: const [
          GrowthPoint(
            indicator: GrowthIndicator.weightForAge,
            sex: Sex.female,
            value: 14.0,
            referencePosition: 36,
            l: 1,
            m: 13.9,
            s: 0.1,
            zScore: 0.1,
            percentile: 54.0,
          ),
          GrowthPoint(
            indicator: GrowthIndicator.lengthForAge,
            sex: Sex.female,
            value: 95.0,
            referencePosition: 36,
            l: 1,
            m: 95.1,
            s: 0.04,
            zScore: 0.0,
            percentile: 50.0,
          ),
          GrowthPoint(
            indicator: GrowthIndicator.bmiForAge,
            sex: Sex.female,
            value: 15.5,
            referencePosition: 36,
            l: 1,
            m: 15.4,
            s: 0.08,
            zScore: 0.1,
            percentile: 54.0,
          ),
          GrowthPoint(
            indicator: GrowthIndicator.headCircumferenceForAge,
            sex: Sex.female,
            value: 48.5,
            referencePosition: 36,
            l: 1,
            m: 48.5,
            s: 0.03,
            zScore: 0.0,
            percentile: 50.0,
          ),
          GrowthPoint(
            indicator: GrowthIndicator.armCircumferenceForAge,
            sex: Sex.female,
            value: 15.7,
            referencePosition: 36,
            l: 1,
            m: 15.7,
            s: 0.08,
            zScore: 0.0,
            percentile: 50.0,
          ),
          GrowthPoint(
            indicator: GrowthIndicator.tricepsSkinfoldForAge,
            sex: Sex.female,
            value: 8.5,
            referencePosition: 36,
            l: 1,
            m: 8.5,
            s: 0.18,
            zScore: 0.0,
            percentile: 50.0,
          ),
          GrowthPoint(
            indicator: GrowthIndicator.subscapularSkinfoldForAge,
            sex: Sex.female,
            value: 6.2,
            referencePosition: 36,
            l: 1,
            m: 6.2,
            s: 0.2,
            zScore: 0.0,
            percentile: 50.0,
          ),
        ],
      );

      final report = ResultReportMapper.fromRound(
        result: result,
        patientName: 'Sofía',
      );

      final refsByIndicator = {
        for (final row in report.indicators) row.indicator: row.referenceLabel,
      };

      expect(
        refsByIndicator[GrowthIndicator.weightForAge],
        'OMS 2006 · Peso/Edad 0–5 años',
      );
      expect(
        refsByIndicator[GrowthIndicator.lengthForAge],
        'OMS 2006 · Estatura/Edad 2–5 años',
      );
      expect(
        refsByIndicator[GrowthIndicator.bmiForAge],
        'OMS 2006 · IMC/Edad 0–5 años',
      );
      expect(
        refsByIndicator[GrowthIndicator.headCircumferenceForAge],
        'OMS 2006 · Perímetro cefálico 0–5 años',
      );
      expect(
        refsByIndicator[GrowthIndicator.armCircumferenceForAge],
        'OMS 2006 · Perímetro brazal 3 meses–5 años',
      );
      expect(
        refsByIndicator[GrowthIndicator.tricepsSkinfoldForAge],
        'OMS 2006 · Pliegue tríceps 3 meses–5 años',
      );
      expect(
        refsByIndicator[GrowthIndicator.subscapularSkinfoldForAge],
        'OMS 2006 · Pliegue subescapular 3 meses–5 años',
      );
      for (final ref in refsByIndicator.values) {
        expect(ref, isNot(contains('60 meses')));
      }
    });
  });
}
