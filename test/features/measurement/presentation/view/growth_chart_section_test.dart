import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/features/measurement/presentation/view/growth_chart_section.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/growth_chart_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_indicator_selector.dart';
import 'package:provider/provider.dart';

import '../../../../support/fake_who_standard_repository.dart';

final _profile = PatientProfile(
  sex: Sex.female,
  birthDate: DateTime.utc(2024, 1, 1),
  measurementDate: DateTime.utc(2024, 10, 1),
);

Future<GrowthResult> _round() async =>
    GrowthCalculator(FakeWhoStandardRepository()).calculate(
      measurements: Measurements(weight: 7.5, height: 67),
      profile: _profile,
    );

Future<void> _pumpSection(
  WidgetTester tester, {
  required GrowthChartViewModel viewModel,
  required GrowthResult result,
}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<GrowthChartViewModel>.value(
      value: viewModel,
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 360,
            child: GrowthChartSection(result: result),
          ),
        ),
      ),
    ),
  );
  // The read is scheduled after the frame that asked for it.
  await tester.pumpAndSettle();
}

GrowthChartViewModel _viewModel({Object? failure}) => GrowthChartViewModel(
  GrowthCurveCalculator(FakeWhoStandardRepository(failure: failure)),
);

void main() {
  testWidgets('charts the WHO curves of the round', (tester) async {
    await _pumpSection(tester, viewModel: _viewModel(), result: await _round());

    expect(find.byType(GrowthChart), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('keeps the card, the legend and the selector while loading', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<GrowthChartViewModel>.value(
        value: _viewModel(),
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 360,
              child: GrowthChartSection(result: await _round()),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(GrowthChartCard), findsOneWidget);
    expect(find.byType(GrowthChartIndicatorSelector), findsOneWidget);
    expect(find.text('CURVAS DE CRECIMIENTO'), findsOneWidget);
    expect(find.text('Meses de edad'), findsOneWidget);
  });

  testWidgets('states the WHO failure instead of an empty graph', (
    tester,
  ) async {
    await _pumpSection(
      tester,
      viewModel: _viewModel(
        failure: const WhoStandardNotAvailableException(
          'The "weightForAge" standard has no rows.',
        ),
      ),
      result: await _round(),
    );

    expect(find.byType(GrowthChart), findsNothing);
    expect(
      find.text('The "weightForAge" standard has no rows.'),
      findsOneWidget,
    );
  });

  testWidgets('switching the indicator charts the other curves', (
    tester,
  ) async {
    final viewModel = _viewModel();

    await _pumpSection(tester, viewModel: viewModel, result: await _round());

    await tester.tap(find.text('Talla'));
    await tester.pumpAndSettle();

    expect(viewModel.selected, GrowthChartIndicator.height);
    expect(find.byType(GrowthChart), findsOneWidget);
  });

  testWidgets('dismisses an open readout on outside tap or indicator switch', (
    tester,
  ) async {
    final viewModel = _viewModel();
    await _pumpSection(tester, viewModel: viewModel, result: await _round());

    final chartCenter = tester.getCenter(find.byType(GrowthChart));
    await tester.tapAt(chartCenter);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('growth-chart-readout')), findsOneWidget);

    await tester.tap(find.text('CURVAS DE CRECIMIENTO'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('growth-chart-readout')), findsNothing);

    await tester.tapAt(chartCenter);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('growth-chart-readout')), findsOneWidget);

    await tester.tap(find.text('Talla'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('growth-chart-readout')), findsNothing);
  });
}
