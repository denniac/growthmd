import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/domain/models/result_report.dart';
import 'package:growthmd/domain/models/growth_indicator.dart';
import 'package:growthmd/domain/models/growth_status.dart';
import 'package:growthmd/domain/models/measurements.dart';
import 'package:growthmd/ui/results/models/report_qr_codec.dart';

void main() {
  group('ReportQrCodec', () {
    test(
      'encodes and decodes a full 9-indicator report with diacritics and minus signs',
      () {
        final indicators = [
          for (var idx = 0; idx < GrowthIndicator.values.length; idx++)
            ResultReportIndicator(
              indicator: GrowthIndicator.values[idx],
              indicatorLabel: 'IND_$idx',
              valueLabel: '${10 + idx}.5',
              unitLabel: 'kg',
              percentileLabel: idx == 0 ? 'P<1' : 'P${15 + idx}',
              zScoreLabel: idx.isEven ? '−1.${idx}5' : '+0.${idx}5',
              status: GrowthStatus.values[idx % GrowthStatus.values.length],
              statusLabel: 'STATUS',
              referenceLabel: 'OMS 2006',
            ),
        ];

        const measurements = [
          ResultReportMeasurement(label: 'Peso', valueLabel: '10.5 kg'),
          ResultReportMeasurement(label: 'Longitud', valueLabel: '78 cm'),
          ResultReportMeasurement(
            label: 'Perímetro cefálico',
            valueLabel: '45.2 cm',
          ),
          ResultReportMeasurement(
            label: 'Perímetro brazal',
            valueLabel: '14.5 cm',
          ),
          ResultReportMeasurement(
            label: 'Pliegue tríceps',
            valueLabel: '8.2 mm',
          ),
          ResultReportMeasurement(
            label: 'Pliegue subescapular',
            valueLabel: '6.8 mm',
          ),
        ];

        final url = ReportQrCodec.encode(
          patientName: 'María José Ñáñez',
          sexLabel: 'Femenino',
          birthDateLabel: '01/07/2024',
          measurementDateLabel: '01/01/2025 09:05',
          ageLabel: '6 meses',
          ageDays: 184,
          posturePosition: LengthMeasurementPosition.standing,
          postureAdjustmentCode: 1,
          recordedMeasurements: measurements,
          indicators: indicators,
          professionalName: 'Dra. Camila Torres',
          professionalSubtitle: 'Pediatría · RM 12345',
        );

        expect(url, startsWith('https://denniac.github.io/growthmd/#z1.'));
        expect(url.length, lessThan(600));

        final fragment = Uri.parse(url).fragment;
        expect(fragment, startsWith('z1.'));
        final token = fragment.substring(3);
        expect(token, isNot(contains('+')));
        expect(token, isNot(contains('/')));
        expect(token, isNot(contains('=')));
        expect(token, isNot(contains(RegExp(r'\s'))));

        final decoded = ReportQrCodec.decode(url);
        expect(decoded.patientName, 'María José Ñáñez');
        expect(decoded.sexCode, 'F');

        final compressedBytes = base64Url.decode(base64Url.normalize(token));
        final rawJson = utf8.decode(
          ZLibCodec(raw: true).decode(compressedBytes),
        );
        final payloadMap = jsonDecode(rawJson) as Map<String, Object?>;
        expect(payloadMap.containsKey('id'), isFalse);
        expect(decoded.birthDateLabel, '01/07/2024');
        expect(decoded.measurementDateLabel, '01/01/2025 09:05');
        expect(decoded.ageLabel, '6 meses');
        expect(decoded.ageDays, 184);
        expect(decoded.postureCode, 'S');
        expect(decoded.postureAdjustmentCode, 1);
        expect(decoded.professionalName, 'Dra. Camila Torres');
        expect(decoded.professionalSubtitle, 'Pediatría · RM 12345');

        expect(decoded.recordedMeasurements, hasLength(6));
        expect(decoded.recordedMeasurements.first.label, 'Peso');
        expect(decoded.recordedMeasurements.first.valueLabel, '10.5 kg');

        expect(decoded.indicators, hasLength(9));
        expect(decoded.indicators.map((i) => i.indicatorCode), [
          'wfa',
          'lfa',
          'wfl',
          'bmi',
          'hcfa',
          'acfa',
          'tsfa',
          'ssfa',
          'wfh',
        ]);
        expect(decoded.indicators.first.percentileLabel, 'P<1');
        expect(decoded.indicators.first.zScoreLabel, '−1.05');
        expect(decoded.indicators.first.statusCode, 0);
      },
    );

    test('normalizes baseUrl with or without trailing slash and fragment', () {
      const indicators = [
        ResultReportIndicator(
          indicator: GrowthIndicator.weightForAge,
          indicatorLabel: 'PESO / EDAD',
          valueLabel: '8',
          unitLabel: 'kg',
          percentileLabel: 'P50',
          zScoreLabel: '+0.00',
          status: GrowthStatus.normal,
          statusLabel: 'NORMAL',
          referenceLabel: 'OMS',
        ),
      ];

      final noSlash = ReportQrCodec.encode(
        patientName: 'Lucas',
        sexLabel: 'Masculino',
        birthDateLabel: '01/01/2024',
        measurementDateLabel: '01/01/2025 10:00',
        ageLabel: '1 año',
        ageDays: 366,
        posturePosition: null,
        postureAdjustmentCode: null,
        recordedMeasurements: const [],
        indicators: indicators,
        professionalName: null,
        professionalSubtitle: null,
        baseUrl: 'https://example.com/viewer#old',
      );

      expect(noSlash, startsWith('https://example.com/viewer/#z1.'));
      final decoded = ReportQrCodec.decode(noSlash);
      expect(decoded.sexCode, 'M');
      expect(decoded.postureCode, isNull);
      expect(decoded.postureAdjustmentCode, isNull);
      expect(decoded.recordedMeasurements, isEmpty);
      expect(decoded.professionalName, isNull);
    });

    test('decodes v1 uncompressed fragment including legacy id field', () {
      final json = jsonEncode({
        'p': 'Sofía',
        'id': '1098765432',
        's': 'F',
        'b': '01/01/2024',
        'd': '01/07/2024 08:00',
        'a': '6 meses',
        'ad': 182,
        'po': 'R',
        'pa': -1,
        'i': [
          ['wfa', '7.2', 'P45', '−0.12', 0],
        ],
      });
      final token = base64UrlEncode(utf8.encode(json)).replaceAll('=', '');
      final decoded = ReportQrCodec.decode(
        'https://denniac.github.io/growthmd/#v1.$token',
      );

      expect(decoded.patientName, 'Sofía');
      expect(decoded.postureCode, 'R');
      expect(decoded.postureAdjustmentCode, -1);
      expect(decoded.indicators.single.indicatorCode, 'wfa');
    });

    test('throws FormatException on invalid payloads', () {
      expect(() => ReportQrCodec.decode(''), throwsFormatException);
      expect(
        () => ReportQrCodec.decode('https://example.com/'),
        throwsFormatException,
      );
      expect(
        () => ReportQrCodec.decode('https://example.com/#unknown.abc'),
        throwsFormatException,
      );
      expect(
        () => ReportQrCodec.decode('https://example.com/#z1.not_valid_zlib'),
        throwsFormatException,
      );
    });
  });
}
