import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/core/di/injection.dart';
import 'package:growthmd/features/consultation/application/consultation_repository.dart';
import 'package:growthmd/features/consultation/domain/consultation.dart';
import 'package:growthmd/features/consultation/domain/professional.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/features/patient/presentation/viewmodel/patient_viewmodel.dart';
import 'package:growthmd/main.dart';

final _patient = Patient(
  id: 1000000001,
  fullName: 'Ana Ruiz',
  birthDate: DateTime.utc(2024, 3, 1),
  sex: Sex.female,
);

class _FakePatientRepository implements PatientRepository {
  @override
  Future<Patient> getPatient(int id) =>
      throw UnimplementedError('not used here');

  @override
  Future<List<Patient>> getPatients() async => [_patient];
}

class _FakeConsultationRepository implements ConsultationRepository {
  @override
  Future<List<Consultation>> getRecentConsultations(int limit) async => [
    Consultation(
      patient: _patient,
      professional: Professional(
        id: 1,
        fullName: 'Dr. House',
        birthDate: DateTime.utc(1980, 1, 1),
      ),
      consultationDate: DateTime.utc(2025, 6, 15, 14, 30),
      age: '14 meses',
      weight: '7.4 kg',
      status: PatientConsultationStatus.normal,
    ),
  ];

  @override
  Future<Professional> getLoggedInProfessional() async =>
      throw UnimplementedError('not used here');
}

/// The calculate button sits below the fold on the default test surface, so
/// it has to be scrolled into view before it can be tapped.
Future<void> _tapCalculate(WidgetTester tester) async {
  final button = find.text('Calcular percentiles');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    getIt.reset();
    // Registered as singletons so the test can reach the exact instances the
    // provider tree hands to the pages; a factory would mint a second copy.
    getIt.registerSingleton<PatientViewModel>(
      PatientViewModel(_FakePatientRepository()),
    );
    getIt.registerSingleton<MeasurementViewModel>(MeasurementViewModel());
    getIt.registerSingleton<HistoryViewModel>(
      HistoryViewModel(_FakeConsultationRepository()),
    );
  });

  tearDown(getIt.reset);

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const MainApp());
    await tester.pumpAndSettle();
  }

  testWidgets('boots into the measurement tab', (tester) async {
    await pumpApp(tester);

    expect(find.text('NOMBRE DEL PACIENTE'), findsOneWidget);
    expect(find.text('PESO'), findsOneWidget);
  });

  testWidgets('the results tab shows an explicit empty state', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('RESULTADOS'));
    await tester.pumpAndSettle();

    expect(
      find.text('Aún no hay resultados.'),
      findsOneWidget,
      reason: 'tapping the tab before calculating must not show a blank page',
    );
  });

  testWidgets('the history tab loads and renders the consultation', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('HISTORIAL'));
    await tester.pumpAndSettle();

    expect(find.text('CONSULTAS RECIENTES'), findsOneWidget);
    expect(find.text('Ana Ruiz'), findsOneWidget);
    expect(find.text('NORMAL'), findsOneWidget);
  });

  testWidgets('switching tabs preserves the typed measurements', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.enterText(find.widgetWithText(TextField, '0.0'), '7.2');
    await tester.enterText(find.widgetWithText(TextField, '0'), '68');
    await tester.pump();

    await tester.tap(find.text('RESULTADOS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MEDIR'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '7.2'), findsOneWidget);
    expect(find.widgetWithText(TextField, '68'), findsOneWidget);
  });

  testWidgets('calculating with a resolved patient publishes a result', (
    tester,
  ) async {
    await pumpApp(tester);

    // Resolve the patient the way the autocomplete does.
    getIt<MeasurementViewModel>().selectPatient(
      SelectedPatientByInstance(_patient),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, '0.0'), '7.2');
    await tester.enterText(find.widgetWithText(TextField, '0'), '68');
    await tester.pump();

    await _tapCalculate(tester);

    expect(find.text('RESULTADOS'), findsWidgets);
    expect(find.text('Patient: Ana Ruiz'), findsOneWidget);
    expect(find.text('Weight: 7.2 kg'), findsOneWidget);
    expect(find.text('Height: 68.0 cm'), findsOneWidget);
  });

  testWidgets('an invalid round keeps the results tab empty', (tester) async {
    await pumpApp(tester);

    getIt<MeasurementViewModel>().selectPatient(
      SelectedPatientByInstance(_patient),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, '0.0'), '7.2');
    await tester.enterText(find.widgetWithText(TextField, '0'), '68');
    await tester.pump();
    await _tapCalculate(tester);

    // Back to MEDIR, wipe the weight and try again.
    await tester.tap(find.text('MEDIR'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '7.2'), '');
    await tester.pump();
    await _tapCalculate(tester);

    expect(
      find.text('Ingresa un peso válido.'),
      findsOneWidget,
      reason: 'an invalid round must not publish a result',
    );
  });
}
