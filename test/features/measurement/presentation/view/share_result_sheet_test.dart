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
import 'package:growthmd/features/measurement/presentation/view/widgets/share_result_sheet.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/result_share_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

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

Future<void> _pumpSheet(
  WidgetTester tester,
  ResultShareViewModel viewModel,
  ResultReport report,
) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<ResultShareViewModel>.value(
      value: viewModel,
      child: MaterialApp(
        home: Scaffold(body: ShareResultSheet(report: report)),
      ),
    ),
  );
}

void main() {
  group('ShareResultSheet', () {
    testWidgets('renders offline QR summary and read-only label', (
      tester,
    ) async {
      final report = _sampleReport();
      final viewModel = ResultShareViewModel(
        _FakePdfGenerator(),
        _FakeShareChannel(),
      );

      await _pumpSheet(tester, viewModel, report);

      expect(find.text('Compartir resultado'), findsOneWidget);
      expect(find.text('Ana Ruiz'), findsOneWidget);
      expect(find.text('Solo lectura · Sin conexión'), findsOneWidget);

      final qrFinder = find.byKey(const Key('share_result_qr_code'));
      expect(qrFinder, findsOneWidget);
      final qr = tester.widget<QrImageView>(qrFinder);
      expect(qr.size, 220);
      expect(
        report.qrPayload,
        startsWith('https://denniac.github.io/growthmd/#z1.'),
      );
      expect(
        find.descendant(of: qrFinder, matching: find.byType(CustomPaint)),
        findsWidgets,
      );
    });

    testWidgets(
      'disables Compartir PDF while in flight and shows local save path',
      (tester) async {
        final completer = Completer<Uint8List>();
        var sharedFile = '';
        final viewModel = ResultShareViewModel(
          _FakePdfGenerator(onGenerate: (_) => completer.future),
          _FakeShareChannel(
            onShare: (fileName) async {
              sharedFile = fileName;
              return ResultShareSavedLocally('/tmp/$fileName');
            },
          ),
        );
        final report = _sampleReport();

        await _pumpSheet(tester, viewModel, report);

        await tester.tap(find.text('Compartir PDF'));
        await tester.pump();

        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(button.onPressed, isNull);

        completer.complete(Uint8List.fromList([1, 2, 3]));
        await tester.pumpAndSettle();

        expect(sharedFile, report.suggestedFileName);
        expect(
          find.text(
            'PDF guardado localmente: /tmp/${report.suggestedFileName}',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('displays inline error when PDF generation fails', (
      tester,
    ) async {
      final viewModel = ResultShareViewModel(
        _FakePdfGenerator(onGenerate: (_) async => throw StateError('fail')),
        _FakeShareChannel(),
      );

      await _pumpSheet(tester, viewModel, _sampleReport());
      await tester.tap(find.text('Compartir PDF'));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo generar el reporte PDF.'), findsOneWidget);
    });
  });
}
