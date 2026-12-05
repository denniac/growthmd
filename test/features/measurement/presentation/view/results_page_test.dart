import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/core/ui/widgets/custom_scaffold.dart';
import 'package:growthmd/features/measurement/application/result_report.dart';
import 'package:growthmd/features/measurement/application/result_share_service.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/presentation/view/results_page.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/results_patient_header.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/share_result_sheet.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/growth_chart_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/result_share_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:provider/provider.dart';

import '../../../../support/fake_who_standard_repository.dart';

class _FakePdfGenerator implements ResultPdfGenerator {
  @override
  Future<Uint8List> generate(ResultReport report) async =>
      Uint8List.fromList([37, 80, 68, 70]);
}

class _FakeShareChannel implements ResultShareChannel {
  @override
  Future<ResultShareOutcome> sharePdf({
    required Uint8List bytes,
    required String fileName,
    required String subject,
    required String text,
  }) async => const ResultShareShared();
}

/// The date the tests measure at, so the age in the header is an assertion and
/// not whatever the wall clock says.
final _today = DateTime.utc(2025, 1, 1);

/// A roster patient whose birth date is six months before [_today].
final _patient = Patient(
  id: 1000000001,
  fullName: 'Ana Ruiz',
  birthDate: DateTime.utc(2024, 7, 1),
  sex: Sex.female,
);

MeasurementViewModel _viewModel() => MeasurementViewModel(
  GrowthCalculator(FakeWhoStandardRepository()),
  clock: () => _today,
);

Future<void> _pumpPage(
  WidgetTester tester,
  MeasurementViewModel viewModel, {
  VoidCallback? onNewMeasurement,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<MeasurementViewModel>.value(value: viewModel),
        ChangeNotifierProvider<GrowthChartViewModel>(
          create: (_) => GrowthChartViewModel(
            GrowthCurveCalculator(FakeWhoStandardRepository()),
          ),
        ),
        ChangeNotifierProvider<ResultShareViewModel>(
          create: (_) =>
              ResultShareViewModel(_FakePdfGenerator(), _FakeShareChannel()),
        ),
      ],
      child: MaterialApp(
        home: CustomScaffold(
          body: ResultsPage(onNewMeasurement: onNewMeasurement),
        ),
      ),
    ),
  );
}

/// Drives the view model through a resolved patient and a valid round, which is
/// what the MEDIR tab does before the results tab is opened.
Future<void> _calculate(
  MeasurementViewModel viewModel, {
  String headCircumference = '43',
}) async {
  viewModel.selectPatient(SelectedPatientByInstance(_patient));
  viewModel.validateAndCommit(
    weightText: '7.5',
    heightText: '67',
    headCircumferenceText: headCircumference,
  );

  await viewModel.calculatePercentiles();
}

/// Every card of the row, in the order the page laid them out.
List<Rect> _cards(WidgetTester tester) => tester
    .widgetList<GrowthResultCard>(find.byType(GrowthResultCard))
    .map((card) => tester.getRect(find.byWidget(card)))
    .toList();

void main() {
  testWidgets('shows no header until a round has been calculated', (
    tester,
  ) async {
    var navigated = 0;

    await _pumpPage(tester, _viewModel(), onNewMeasurement: () => navigated++);

    expect(find.byType(ResultsPatientHeader), findsNothing);
    expect(find.text('Ningún resultado seleccionado.'), findsOneWidget);

    final emptyIcon = tester.widget<Icon>(find.byIcon(Icons.insights_outlined));
    final emptyTitle = tester.widget<Text>(
      find.text('Ningún resultado seleccionado.'),
    );
    final emptyMessage = tester.widget<Text>(
      find.text(
        'Registra una medición en la pestaña MEDIR o abre una guardada en '
        'HISTORIAL para ver sus percentiles.',
      ),
    );
    expect(emptyIcon.color, const Color(0xFF94A3B8));
    expect(emptyTitle.style?.color, const Color(0xFF101820));
    expect(emptyMessage.style?.color, const Color(0xFF64748B));

    // The reference key belongs to a round: a blank results tab has no chart
    // to read a key under, but it still offers the shortcut back to MEDIR.
    expect(find.text('REFERENCIA Z-SCORE OMS'), findsNothing);
    expect(find.text('Compartir resultado'), findsNothing);
    expect(find.text('← Nueva medición'), findsOneWidget);

    await tester.tap(find.text('← Nueva medición'));
    await tester.pumpAndSettle();

    expect(navigated, 1);
  });

  testWidgets('heads the results with the patient the round was measured for', (
    tester,
  ) async {
    final viewModel = _viewModel();
    await _calculate(viewModel);
    await _pumpPage(tester, viewModel);

    expect(find.byType(ResultsPatientHeader), findsOneWidget);
    expect(find.text('Ana Ruiz'), findsOneWidget);
  });

  testWidgets('states the sex and the age the standards were read at', (
    tester,
  ) async {
    final viewModel = _viewModel();
    await _calculate(viewModel);
    await _pumpPage(tester, viewModel);

    expect(find.text('Femenino · 6 meses'), findsOneWidget);
  });

  testWidgets('states the WHO coverage once, and never under a card', (
    tester,
  ) async {
    final viewModel = _viewModel();
    await _calculate(viewModel);
    await _pumpPage(tester, viewModel);

    expect(find.text('PERCENTILES OMS (0–5 AÑOS)'), findsOneWidget);
    expect(find.textContaining('Referencia OMS'), findsNothing);
  });

  testWidgets('reads the cards below the patient header', (tester) async {
    final viewModel = _viewModel();
    await _calculate(viewModel);
    await _pumpPage(tester, viewModel);

    final header = tester.getRect(find.byType(ResultsPatientHeader));
    final firstCard = tester.getRect(find.text('PESO / EDAD'));

    expect(
      firstCard.top,
      greaterThan(header.bottom),
      reason: 'the cards are the content under the header, not part of it',
    );
  });

  group('the list of cards', () {
    testWidgets('stacks every indicator vertically at a uniform height', (
      tester,
    ) async {
      final viewModel = _viewModel();
      await _calculate(viewModel);
      await _pumpPage(tester, viewModel);

      final cards = _cards(tester);

      expect(cards, hasLength(4));
      expect(
        cards.map((card) => card.left).toSet(),
        hasLength(1),
        reason: 'every card aligns to the same left edge in the vertical list',
      );
      expect(cards.map((card) => card.height).toSet(), {
        GrowthResultCard.height,
      });
    });

    testWidgets('gives every card the full width of the list', (tester) async {
      final viewModel = _viewModel();
      await _calculate(viewModel);
      await _pumpPage(tester, viewModel);

      final cards = _cards(tester);
      final widths = cards.map((card) => card.width).toSet();
      final surface = tester.getSize(find.byType(CustomScrollView)).width;

      expect(widths, hasLength(1));
      // 16px of page padding on each side.
      expect(cards.first.width, closeTo(surface - 32, 0.01));
    });

    testWidgets('separates the cards by the same gap throughout', (
      tester,
    ) async {
      final viewModel = _viewModel();
      await _calculate(viewModel);
      await _pumpPage(tester, viewModel);

      final cards = _cards(tester);
      final gaps = <double>{
        for (var i = 1; i < cards.length; i++)
          cards[i].top - cards[i - 1].bottom,
      };

      expect(gaps, {GrowthResultCard.gap});
    });

    testWidgets('reads the indicators in the clinical order, whatever the '
        'calculator emitted', (tester) async {
      final viewModel = _viewModel();
      await _calculate(viewModel);
      await _pumpPage(tester, viewModel);

      const indicators = [
        'PESO / EDAD',
        'TALLA / EDAD',
        'IMC / EDAD',
        'PERÍMETRO CEFÁLICO / EDAD',
      ];

      final topOf = {
        for (final indicator in indicators)
          indicator: tester.getTopLeft(find.text(indicator)).dy,
      };

      expect(
        indicators.toList()..sort((a, b) => topOf[a]!.compareTo(topOf[b]!)),
        indicators,
        reason:
            'a fixed position per indicator lets a professional scan the list '
            'without searching, and BMI follows the measures it is derived from',
      );
    });

    testWidgets('leaves out the card of an indicator that was not measured', (
      tester,
    ) async {
      final viewModel = _viewModel();
      await _calculate(viewModel, headCircumference: '');
      await _pumpPage(tester, viewModel);

      expect(find.byType(GrowthResultCard), findsNWidgets(3));
      expect(find.text('PERÍMETRO CEFÁLICO / EDAD'), findsNothing);
      expect(find.text('IMC / EDAD'), findsOneWidget);
    });
  });

  group('the reference key and the new measurement action', () {
    Future<void> scrollToBottom(WidgetTester tester) async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'sits under the chart, key first, then share and new measurement',
      (tester) async {
        final viewModel = _viewModel();
        await _calculate(viewModel);
        await _pumpPage(tester, viewModel);

        await scrollToBottom(tester);

        final keyBottom = tester.getBottomLeft(
          find.text('REFERENCIA Z-SCORE OMS'),
        );
        final shareTop = tester.getTopLeft(find.text('Compartir resultado'));
        final shareBottom = tester.getBottomLeft(
          find.text('Compartir resultado'),
        );
        final buttonTop = tester.getTopLeft(find.text('← Nueva medición'));

        expect(find.text('REFERENCIA Z-SCORE OMS'), findsOneWidget);
        expect(find.text('Compartir resultado'), findsOneWidget);
        expect(find.text('← Nueva medición'), findsOneWidget);
        expect(
          shareTop.dy,
          greaterThan(keyBottom.dy),
          reason: 'the share action sits under the z-score key',
        );
        expect(
          buttonTop.dy,
          greaterThan(shareBottom.dy),
          reason: 'Nueva medición sits below the share action',
        );
      },
    );

    testWidgets('Compartir resultado opens ShareResultSheet', (tester) async {
      final viewModel = _viewModel();
      await _calculate(viewModel);
      await _pumpPage(tester, viewModel);

      await scrollToBottom(tester);
      await tester.ensureVisible(find.text('Compartir resultado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compartir resultado'));
      await tester.pumpAndSettle();

      expect(find.byType(ShareResultSheet), findsOneWidget);
      expect(find.byKey(const Key('share_result_qr_code')), findsOneWidget);
    });

    testWidgets('Nueva medición clears the round and hands navigation back', (
      tester,
    ) async {
      final viewModel = _viewModel();
      await _calculate(viewModel);
      var navigated = 0;

      await _pumpPage(tester, viewModel, onNewMeasurement: () => navigated++);
      await scrollToBottom(tester);

      await tester.tap(find.text('← Nueva medición'));
      await tester.pumpAndSettle();

      expect(navigated, 1);
      expect(
        viewModel.result,
        isNull,
        reason:
            'the action starts a fresh round rather than leaving the old '
            'percentiles readable as the answer to it',
      );
      expect(
        viewModel.patient,
        _patient,
        reason: 'a new measurement can be taken for the same patient',
      );
    });
  });
}
