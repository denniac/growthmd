import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/history/presentation/view/history_page.dart';
import 'package:growthmd/features/history/presentation/view/widgets/measurement_history_card.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/application/measurement_repository.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurement_record.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/new_measurement_button.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../support/fake_who_standard_repository.dart';

final _ana = Patient(
  id: 1000000001,
  fullName: 'Ana Ruiz',
  birthDate: DateTime.utc(2024, 3, 1),
  sex: Sex.female,
);

final _sofia = Patient(
  id: 1000000002,
  fullName: 'Sofía Núñez',
  birthDate: DateTime.utc(2024, 5, 1),
  sex: Sex.female,
);

MeasurementRecord _record({
  required String id,
  required Patient patient,
  double weight = 7.4,
}) {
  final profile = PatientProfile(
    sex: patient.sex,
    birthDate: patient.birthDate,
    measurementDate: DateTime.utc(2025, 6, 15, 14, 30),
  );

  return MeasurementRecord(
    id: id,
    patientId: patient.id,
    measurements: Measurements(weight: weight, height: 68),
    result: GrowthResult(
      profile: profile,
      points: [
        GrowthPoint(
          indicator: GrowthIndicator.weightForAge,
          sex: patient.sex,
          value: weight,
          referencePosition: 15,
          l: 1,
          m: weight,
          s: 1,
          zScore: 0.1,
          percentile: 54,
        ),
      ],
    ),
  );
}

class _FakeMeasurementRepository implements MeasurementRepository {
  _FakeMeasurementRepository({this.records = const []});

  final List<MeasurementRecord> records;

  @override
  Future<List<MeasurementRecord>> getAll() async => records;

  @override
  Future<List<MeasurementRecord>> getForPatient(int patientId) async =>
      records.where((record) => record.patientId == patientId).toList();

  @override
  Future<MeasurementRecord> save({
    required int patientId,
    required Measurements measurements,
    required GrowthResult result,
  }) => throw UnimplementedError('not used in history page tests');
}

class _FakePatientRepository implements PatientRepository {
  _FakePatientRepository({this.patients = const []});

  final List<Patient> patients;

  @override
  Future<Patient> getPatient(int id) =>
      throw UnimplementedError('not used in history page tests');

  @override
  Future<List<Patient>> getPatients() async => patients;

  @override
  Future<Patient> createPatient({
    required String fullName,
    required String nuip,
    required DateTime birthDate,
    required Sex sex,
  }) => throw UnimplementedError('not used in history page tests');
}

Future<void> _pumpHistoryPage(
  WidgetTester tester, {
  required HistoryViewModel historyViewModel,
  required MeasurementViewModel measurementViewModel,
  VoidCallback? onOpenResult,
  VoidCallback? onNewMeasurement,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<HistoryViewModel>.value(value: historyViewModel),
        ChangeNotifierProvider<MeasurementViewModel>.value(
          value: measurementViewModel,
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: HistoryPage(
            onOpenResult: onOpenResult,
            onNewMeasurement: onNewMeasurement,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('empty state shows history icon, copy, CTA, and hides search', (
    tester,
  ) async {
    final historyViewModel = HistoryViewModel(
      _FakeMeasurementRepository(),
      _FakePatientRepository(patients: [_ana]),
    );
    final measurementViewModel = MeasurementViewModel(
      GrowthCalculator(FakeWhoStandardRepository()),
    );
    measurementViewModel.selectPatient(SelectedPatientByInstance(_ana));
    measurementViewModel.validateAndCommit(weightText: '7.4', heightText: '68');
    await measurementViewModel.calculatePercentiles();
    expect(measurementViewModel.result, isNotNull);

    var newMeasurementCalls = 0;

    await _pumpHistoryPage(
      tester,
      historyViewModel: historyViewModel,
      measurementViewModel: measurementViewModel,
      onNewMeasurement: () => newMeasurementCalls++,
    );

    expect(find.byIcon(Icons.history_outlined), findsOneWidget);
    expect(find.text('Todavía no hay mediciones.'), findsOneWidget);
    expect(
      find.text(
        'Registra las mediciones en la pestaña MEDIR para guardarlas en '
        'el historial.',
      ),
      findsOneWidget,
    );
    expect(find.byType(NewMeasurementButton), findsOneWidget);
    expect(find.text('← Nueva medición'), findsOneWidget);
    expect(find.byKey(const Key('history_name_filter_field')), findsNothing);

    await tester.tap(find.text('← Nueva medición'));
    await tester.pumpAndSettle();

    expect(newMeasurementCalls, 1);
    expect(measurementViewModel.result, isNull);
  });

  testWidgets('populated history filters by name and clears via suffix icon', (
    tester,
  ) async {
    final historyViewModel = HistoryViewModel(
      _FakeMeasurementRepository(
        records: [
          _record(id: 'r1', patient: _ana),
          _record(id: 'r2', patient: _sofia, weight: 8.1),
        ],
      ),
      _FakePatientRepository(patients: [_ana, _sofia]),
    );
    final measurementViewModel = MeasurementViewModel(
      GrowthCalculator(FakeWhoStandardRepository()),
    );

    await _pumpHistoryPage(
      tester,
      historyViewModel: historyViewModel,
      measurementViewModel: measurementViewModel,
    );

    expect(find.text('MEDICIONES RECIENTES'), findsOneWidget);
    expect(find.byKey(const Key('history_name_filter_field')), findsOneWidget);
    expect(find.byType(MeasurementHistoryCard), findsNWidgets(2));
    expect(find.byKey(const Key('history_name_filter_clear')), findsNothing);

    await tester.enterText(
      find.byKey(const Key('history_name_filter_field')),
      'sofia',
    );
    await tester.pumpAndSettle();

    expect(find.byType(MeasurementHistoryCard), findsOneWidget);
    expect(find.text('Sofía Núñez'), findsOneWidget);
    expect(find.text('Ana Ruiz'), findsNothing);
    expect(find.byKey(const Key('history_name_filter_clear')), findsOneWidget);

    await tester.tap(find.byKey(const Key('history_name_filter_clear')));
    await tester.pumpAndSettle();

    expect(find.byType(MeasurementHistoryCard), findsNWidgets(2));
    expect(find.text('Ana Ruiz'), findsOneWidget);
    expect(find.text('Sofía Núñez'), findsOneWidget);
  });

  testWidgets('unmatched filter keeps search field and offers Limpiar filtro', (
    tester,
  ) async {
    final historyViewModel = HistoryViewModel(
      _FakeMeasurementRepository(
        records: [_record(id: 'r1', patient: _ana)],
      ),
      _FakePatientRepository(patients: [_ana]),
    );
    final measurementViewModel = MeasurementViewModel(
      GrowthCalculator(FakeWhoStandardRepository()),
    );

    await _pumpHistoryPage(
      tester,
      historyViewModel: historyViewModel,
      measurementViewModel: measurementViewModel,
    );

    await tester.enterText(
      find.byKey(const Key('history_name_filter_field')),
      'Mateo',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('history_name_filter_field')), findsOneWidget);
    expect(find.byIcon(Icons.search_off_rounded), findsOneWidget);
    expect(find.text('No se encontraron mediciones.'), findsOneWidget);
    expect(
      find.text('No hay mediciones registradas para "Mateo".'),
      findsOneWidget,
    );
    expect(find.byType(MeasurementHistoryCard), findsNothing);

    await tester.tap(find.text('Limpiar filtro'));
    await tester.pumpAndSettle();

    expect(find.byType(MeasurementHistoryCard), findsOneWidget);
    expect(find.text('Ana Ruiz'), findsOneWidget);
    expect(find.text('Mateo'), findsNothing);
  });

  testWidgets('tapping a filtered card opens the record in session state', (
    tester,
  ) async {
    final measurementRepo = _FakeMeasurementRepository(
      records: [
        _record(id: 'r1', patient: _ana),
        _record(id: 'r2', patient: _sofia, weight: 8.1),
      ],
    );
    final historyViewModel = HistoryViewModel(
      measurementRepo,
      _FakePatientRepository(patients: [_ana, _sofia]),
    );
    final measurementViewModel = MeasurementViewModel(
      GrowthCalculator(FakeWhoStandardRepository()),
      measurementRepository: measurementRepo,
    );
    var opened = 0;

    await _pumpHistoryPage(
      tester,
      historyViewModel: historyViewModel,
      measurementViewModel: measurementViewModel,
      onOpenResult: () => opened++,
    );

    await tester.enterText(
      find.byKey(const Key('history_name_filter_field')),
      'sofia',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sofía Núñez'));
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(measurementViewModel.patient, _sofia);
    expect(measurementViewModel.result, isNotNull);
  });
}
