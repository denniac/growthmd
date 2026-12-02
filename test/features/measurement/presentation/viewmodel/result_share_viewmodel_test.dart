import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/application/result_report.dart';
import 'package:growthmd/features/measurement/application/result_share_service.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/models/result_report_mapper.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/result_share_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

class _FakePdfGenerator implements ResultPdfGenerator {
  _FakePdfGenerator({this.onGenerate});

  final Future<Uint8List> Function(ResultReport report)? onGenerate;

  @override
  Future<Uint8List> generate(ResultReport report) {
    if (onGenerate != null) return onGenerate!(report);
    return Future.value(Uint8List.fromList([37, 80, 68, 70]));
  }
}

class _FakeShareChannel implements ResultShareChannel {
  _FakeShareChannel({this.onShare});

  final Future<ResultShareOutcome> Function(String fileName)? onShare;

  @override
  Future<ResultShareOutcome> sharePdf({
    required Uint8List bytes,
    required String fileName,
    required String subject,
    required String text,
  }) {
    if (onShare != null) return onShare!(fileName);
    return Future.value(const ResultShareShared());
  }
}

ResultReport _sampleReport() => ResultReportMapper.fromRound(
  result: GrowthResult(
    profile: PatientProfile(
      sex: Sex.female,
      birthDate: DateTime.utc(2024, 7, 1),
      measurementDate: DateTime.utc(2025, 1, 1),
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
    ],
  ),
  patientName: 'Ana Ruiz',
);

void main() {
  group('ResultShareViewModel', () {
    test(
      'tracks isGenerating transitions and completes with ResultShareShared',
      () async {
        final completer = Completer<Uint8List>();
        final viewModel = ResultShareViewModel(
          _FakePdfGenerator(onGenerate: (_) => completer.future),
          _FakeShareChannel(),
        );

        final states = <bool>[];
        viewModel.addListener(() => states.add(viewModel.isGenerating));

        final future = viewModel.sharePdf(_sampleReport());
        expect(viewModel.isGenerating, isTrue);

        completer.complete(Uint8List.fromList([1, 2, 3]));
        final outcome = await future;

        expect(outcome, isA<ResultShareShared>());
        expect(viewModel.isGenerating, isFalse);
        expect(viewModel.errorMessage, isNull);
        expect(viewModel.lastOutcome, isA<ResultShareShared>());
        expect(states, [true, false]);
      },
    );

    test('records ResultShareDismissed and ResultShareSavedLocally', () async {
      final dismissedVm = ResultShareViewModel(
        _FakePdfGenerator(),
        _FakeShareChannel(onShare: (_) async => const ResultShareDismissed()),
      );
      expect(
        await dismissedVm.sharePdf(_sampleReport()),
        isA<ResultShareDismissed>(),
      );
      expect(dismissedVm.errorMessage, isNull);

      final savedVm = ResultShareViewModel(
        _FakePdfGenerator(),
        _FakeShareChannel(
          onShare: (_) async =>
              const ResultShareSavedLocally('/tmp/report.pdf'),
        ),
      );
      final outcome = await savedVm.sharePdf(_sampleReport());
      expect(outcome, isA<ResultShareSavedLocally>());
      expect(savedVm.errorMessage, isNull);
    });

    test('surfaces PDF generation failures via errorMessage', () async {
      final viewModel = ResultShareViewModel(
        _FakePdfGenerator(onGenerate: (_) async => throw StateError('boom')),
        _FakeShareChannel(),
      );

      final outcome = await viewModel.sharePdf(_sampleReport());

      expect(outcome, isA<ResultShareFailure>());
      expect(viewModel.isGenerating, isFalse);
      expect(viewModel.errorMessage, 'No se pudo generar el reporte PDF.');
    });

    test('surfaces share channel failures and clears feedback', () async {
      final viewModel = ResultShareViewModel(
        _FakePdfGenerator(),
        _FakeShareChannel(
          onShare: (_) async =>
              const ResultShareFailure('No se pudo compartir el archivo PDF.'),
        ),
      );

      final outcome = await viewModel.sharePdf(_sampleReport());

      expect(outcome, isA<ResultShareFailure>());
      expect(viewModel.errorMessage, 'No se pudo compartir el archivo PDF.');

      viewModel.clearFeedback();
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.lastOutcome, isNull);
    });
  });
}
