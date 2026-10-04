import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/presentation/view/results_page.dart';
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
  MeasurementViewModel viewModel,
) async {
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
      child: const MaterialApp(home: ResultsPage()),
    ),
  );
}

/// Drives the view model through a resolved patient and a valid round, which is
/// what the MEDIR tab does before the results tab is opened.
Future<void> _calculate(MeasurementViewModel viewModel) async {
  viewModel.selectPatient(SelectedPatientByInstance(_patient));
  viewModel.validateAndCommit(weightText: '7.5', heightText: '67');

  await viewModel.calculatePercentiles();
}

void main() {
  testWidgets('shows no header until a round has been calculated', (
    tester,
  ) async {
    await _pumpPage(tester, _viewModel());

    expect(find.byType(ResultsPatientHeader), findsNothing);
    expect(find.text('Aún no hay resultados.'), findsOneWidget);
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
}
