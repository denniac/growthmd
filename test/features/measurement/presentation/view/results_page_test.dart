import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/presentation/view/results_page.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/results_patient_header.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/growth_chart_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:provider/provider.dart';

import '../../../../support/fake_who_standard_repository.dart';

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
      ],
      child: MaterialApp(home: ResultsPage(onNewMeasurement: onNewMeasurement)),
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
    await _pumpPage(tester, _viewModel());

    expect(find.byType(ResultsPatientHeader), findsNothing);
    expect(find.text('Aún no hay resultados.'), findsOneWidget);

    // The reference key and the new measurement action belong to a round: a
    // blank results tab has no chart to read a key under.
    expect(find.text('REFERENCIA Z-SCORE OMS'), findsNothing);
    expect(find.text('← Nueva medición'), findsNothing);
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

    expect(find.text('0–60 meses'), findsOneWidget);
    expect(find.textContaining('Referencia OMS'), findsNothing);
  });

  testWidgets('reads the cards below the fixed-height header', (tester) async {
    final viewModel = _viewModel();
    await _calculate(viewModel);
    await _pumpPage(tester, viewModel);

    final header = tester.getRect(find.byType(ResultsPatientHeader));
    final firstCard = tester.getRect(find.text('PESO / EDAD'));

    expect(header.height, 138);
    expect(
      firstCard.top,
      greaterThan(header.bottom),
      reason: 'the cards are the content under the band, not part of it',
    );
  });

  group('the row of cards', () {
    testWidgets('lays every indicator of the round out on one line', (
      tester,
    ) async {
      final viewModel = _viewModel();
      await _calculate(viewModel);
      await _pumpPage(tester, viewModel);

      final cards = _cards(tester);

      expect(cards, hasLength(4));
      expect(
        cards.map((card) => card.top).toSet(),
        hasLength(1),
        reason:
            'the four metrics share one row so they can be compared across, '
            'which is the whole point of laying them out horizontally',
      );
      expect(cards.map((card) => card.height).toSet(), {
        GrowthResultCard.height,
      });
    });

    testWidgets('gives every card the same width and the whole row', (
      tester,
    ) async {
      final viewModel = _viewModel();
      await _calculate(viewModel);
      await _pumpPage(tester, viewModel);

      final cards = _cards(tester);
      final widths = cards.map((card) => card.width).toSet();
      final surface = tester.getSize(find.byType(CustomScrollView)).width;

      expect(widths, hasLength(1));
      expect(
        cards.fold<double>(0, (sum, card) => sum + card.width),
        lessThan(surface),
      );

      // 20 of page padding on each side and a 12 gap between each pair.
      final expected = (surface - 40 - 3 * GrowthResultCard.gap) / cards.length;

      expect(cards.first.width, closeTo(expected, 0.01));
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
          cards[i].left - cards[i - 1].right,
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
        'P. CEF. / EDAD',
      ];

      final leftOf = {
        for (final indicator in indicators)
          indicator: tester.getTopLeft(find.text(indicator)).dx,
      };

      expect(
        indicators.toList()..sort((a, b) => leftOf[a]!.compareTo(leftOf[b]!)),
        indicators,
        reason:
            'a fixed position per indicator is what lets a professional find '
            'a measure without reading the row, and BMI comes after the '
            'measures it is derived from',
      );
    });

    testWidgets('leaves out the card of an indicator that was not measured', (
      tester,
    ) async {
      final viewModel = _viewModel();
      await _calculate(viewModel, headCircumference: '');
      await _pumpPage(tester, viewModel);

      expect(find.byType(GrowthResultCard), findsNWidgets(3));
      expect(find.text('P. CEF. / EDAD'), findsNothing);
      expect(find.text('IMC / EDAD'), findsOneWidget);
    });
  });

  group('the reference key and the new measurement action', () {
    Future<void> scrollToBottom(WidgetTester tester) async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }

    testWidgets('sits under the chart, key first and the button below it', (
      tester,
    ) async {
      final viewModel = _viewModel();
      await _calculate(viewModel);
      await _pumpPage(tester, viewModel);

      await scrollToBottom(tester);

      final keyBottom = tester.getBottomLeft(
        find.text('REFERENCIA Z-SCORE OMS'),
      );
      final buttonTop = tester.getTopLeft(find.text('← Nueva medición'));

      expect(find.text('REFERENCIA Z-SCORE OMS'), findsOneWidget);
      expect(find.text('← Nueva medición'), findsOneWidget);
      expect(
        buttonTop.dy,
        greaterThan(keyBottom.dy),
        reason: 'the button is the action under the key, not inside it',
      );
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
