import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/adapter/pdf/who_result_pdf_generator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/models/result_report_mapper.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:pdf/widgets.dart' as pw;

Future<WhoPdfFonts> _loadLocalFonts() async {
  final sansBytes = await File(
    'assets/fonts/DMSans-VariableFont_opsz,wght.ttf',
  ).readAsBytes();
  final monoBytes = await File(
    'assets/fonts/JetBrainsMono-VariableFont_wght.ttf',
  ).readAsBytes();

  return WhoPdfFonts(
    sans: pw.Font.ttf(ByteData.sublistView(sansBytes)),
    mono: pw.Font.ttf(ByteData.sublistView(monoBytes)),
  );
}

int _countPdfPages(Uint8List bytes) {
  final content = latin1.decode(bytes);
  return RegExp(r'/Type\s*/Page\b').allMatches(content).length;
}

void main() {
  group('WhoResultPdfGenerator', () {
    test(
      'generates a single-page A4 PDF for a 4-indicator infant round',
      () async {
        final generator = WhoResultPdfGenerator(fontLoader: _loadLocalFonts);
        final report = ResultReportMapper.fromRound(
          result: GrowthResult(
            profile: PatientProfile(
              sex: Sex.female,
              birthDate: DateTime.utc(2024, 7, 1),
              measurementDate: DateTime.utc(2025, 1, 1, 10, 30),
            ),
            points: const [
              GrowthPoint(
                indicator: GrowthIndicator.weightForAge,
                sex: Sex.female,
                value: 7.5,
                referencePosition: 6,
                l: 1,
                m: 7.3,
                s: 0.1,
                zScore: 0.27,
                percentile: 60.6,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.lengthForAge,
                sex: Sex.female,
                value: 67,
                referencePosition: 6,
                l: 1,
                m: 65.7,
                s: 0.04,
                zScore: 0.49,
                percentile: 68.8,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.weightForLength,
                sex: Sex.female,
                value: 7.5,
                referencePosition: 67,
                l: 1,
                m: 7.5,
                s: 0.08,
                zScore: 0,
                percentile: 50,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.bmiForAge,
                sex: Sex.female,
                value: 16.7,
                referencePosition: 6,
                l: 1,
                m: 16.9,
                s: 0.08,
                zScore: -0.15,
                percentile: 44.0,
              ),
            ],
          ),
          patientName: 'Ana Ruiz',
          patientNuip: '1000234567',
          measurements: const Measurements(
            weight: 7.5,
            height: 67,
            lengthPosition: LengthMeasurementPosition.recumbent,
          ),
        );

        final bytes = await generator.generate(report);

        expect(bytes, isNotEmpty);
        expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
        expect(_countPdfPages(bytes), 1);
      },
    );

    test(
      'fits a full 9-indicator round with posture override on one A4 page',
      () async {
        final generator = WhoResultPdfGenerator(fontLoader: _loadLocalFonts);
        final report = ResultReportMapper.fromRound(
          result: GrowthResult(
            profile: PatientProfile(
              sex: Sex.male,
              birthDate: DateTime.utc(2022, 1, 1),
              measurementDate: DateTime.utc(2025, 1, 1, 14, 15),
            ),
            points: const [
              GrowthPoint(
                indicator: GrowthIndicator.weightForAge,
                sex: Sex.male,
                value: 14.3,
                referencePosition: 36,
                l: 1,
                m: 14.3,
                s: 0.1,
                zScore: 0.0,
                percentile: 50.0,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.lengthForAge,
                sex: Sex.male,
                value: 95.4,
                referencePosition: 36,
                l: 1,
                m: 96.1,
                s: 0.04,
                zScore: -0.18,
                percentile: 42.9,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.weightForHeight,
                sex: Sex.male,
                value: 14.3,
                referencePosition: 95.4,
                l: 1,
                m: 14.1,
                s: 0.08,
                zScore: 0.18,
                percentile: 57.1,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.bmiForAge,
                sex: Sex.male,
                value: 15.7,
                referencePosition: 36,
                l: 1,
                m: 15.6,
                s: 0.08,
                zScore: 0.08,
                percentile: 53.2,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.headCircumferenceForAge,
                sex: Sex.male,
                value: 49.5,
                referencePosition: 36,
                l: 1,
                m: 49.5,
                s: 0.03,
                zScore: 0.0,
                percentile: 50.0,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.armCircumferenceForAge,
                sex: Sex.male,
                value: 15.8,
                referencePosition: 36,
                l: 1,
                m: 16.0,
                s: 0.08,
                zScore: -1.15,
                percentile: 12.5,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.tricepsSkinfoldForAge,
                sex: Sex.male,
                value: 8.2,
                referencePosition: 36,
                l: 1,
                m: 8.6,
                s: 0.18,
                zScore: -0.26,
                percentile: 39.7,
              ),
              GrowthPoint(
                indicator: GrowthIndicator.subscapularSkinfoldForAge,
                sex: Sex.male,
                value: 9.8,
                referencePosition: 36,
                l: 1,
                m: 5.9,
                s: 0.2,
                zScore: 2.34,
                percentile: 99.0,
              ),
            ],
          ),
          patientName: 'Martín Álvarez Gómez',
          patientNuip: '1029384756',
          professionalName: 'Dra. Camila Torres',
          professionalSubtitle: 'Pediatría · RM 12345',
          measurements: const Measurements(
            weight: 14.3,
            height: 96.1,
            headCircumference: 49.5,
            armCircumference: 15.8,
            tricepsSkinfold: 8.2,
            subscapularSkinfold: 9.8,
            lengthPosition: LengthMeasurementPosition.recumbent,
          ),
        );

        final bytes = await generator.generate(report);

        expect(bytes, isNotEmpty);
        expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
        expect(_countPdfPages(bytes), 1);
      },
    );
  });
}
