import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/core/di/injection.dart';
import 'package:growthmd/features/consultation/application/consultation_repository.dart';
import 'package:growthmd/features/consultation/domain/consultation.dart';
import 'package:growthmd/features/consultation/domain/professional.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_profile_sheet.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/features/patient/presentation/viewmodel/patient_viewmodel.dart';
import 'package:growthmd/main.dart';

import 'support/fake_who_standard_repository.dart';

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

/// Scoped to the sheet, because the measurement page underneath keeps its own
/// controls in the tree.
Finder _inSheet(Finder matching) =>
    find.descendant(of: find.byType(PatientProfileSheet), matching: matching);

/// The birth date the tests capture: [monthsBack] months ago, on a day every
/// month has.
DateTime _birthDateMonthsAgo(int monthsBack) {
  final today = DateUtils.dateOnly(DateTime.now());
  return DateTime(today.year, today.month - monthsBack, 15);
}

Future<void> _openBirthDatePicker(WidgetTester tester) async {
  await tester.tap(_inSheet(find.text('Selecciona la fecha')));
  await tester.pumpAndSettle();
}

/// Steps the calendar back one month per tap.
Future<void> _goBackMonths(WidgetTester tester, int months) async {
  final previousMonth = find.descendant(
    of: find.byType(CalendarDatePicker),
    matching: find.byIcon(Icons.chevron_left),
  );

  for (var i = 0; i < months; i++) {
    await tester.tap(previousMonth);
    await tester.pumpAndSettle();
  }
}

Future<void> _selectDay(WidgetTester tester, int day) async {
  await tester.tap(
    find.descendant(
      of: find.byType(CalendarDatePicker),
      matching: find.text('$day'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Captures a birth date through the real date picker, so the tests exercise
/// the same path the professional takes.
Future<void> _pickBirthDate(
  WidgetTester tester, {
  required int monthsBack,
  int day = 15,
}) async {
  await _openBirthDatePicker(tester);
  await _goBackMonths(tester, monthsBack);
  await _selectDay(tester, day);
}

Future<void> _enterMeasurements(
  WidgetTester tester, {
  String weight = '7.2',
  String length = '68',
}) async {
  await tester.enterText(find.widgetWithText(TextField, '0.0'), weight);
  await tester.enterText(find.widgetWithText(TextField, '0'), length);
  await tester.pump();
}

void main() {
  setUp(() {
    getIt.reset();
    // Registered as singletons so the test can reach the exact instances the
    // provider tree hands to the pages; a factory would mint a second copy.
    getIt.registerSingleton<PatientViewModel>(
      PatientViewModel(_FakePatientRepository()),
    );
    getIt.registerSingleton<MeasurementViewModel>(
      MeasurementViewModel(GrowthCalculator(FakeWhoStandardRepository())),
    );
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

    await _enterMeasurements(tester);

    await tester.tap(find.text('RESULTADOS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MEDIR'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '7.2'), findsOneWidget);
    expect(find.widgetWithText(TextField, '68'), findsOneWidget);
  });

  testWidgets('calculating with a resolved patient publishes percentiles', (
    tester,
  ) async {
    await pumpApp(tester);

    // Resolve the patient the way the autocomplete does.
    getIt<MeasurementViewModel>().selectPatient(
      SelectedPatientByInstance(_patient),
    );
    await tester.pumpAndSettle();

    await _enterMeasurements(tester);
    await _tapCalculate(tester);

    expect(find.text('RESULTADOS'), findsWidgets);
    expect(find.text('Ana Ruiz'), findsOneWidget);
    expect(find.text('PESO / EDAD'), findsOneWidget);
    expect(find.text('IMC / EDAD'), findsOneWidget);
    expect(find.text('7.2 kg'), findsOneWidget);

    // The card carries the deviation and the percentile on the right of the
    // value, and reads NORMAL when the measurement sits on the median.
    expect(find.textContaining('Z  '), findsNWidgets(3));
    expect(
      find.textContaining('Percentil ', findRichText: true),
      findsNWidgets(3),
    );
    expect(find.text('NORMAL'), findsNWidgets(3));
    expect(find.text('VIGILAR'), findsNothing);
    expect(find.text('ALERTA'), findsNothing);

    // The age comes from the record, so nothing has to be asked for.
    expect(find.byType(PatientProfileSheet), findsNothing);
  });

  testWidgets('a metric off the median band is flagged as VIGILAR', (
    tester,
  ) async {
    await pumpApp(tester);

    getIt<MeasurementViewModel>().selectPatient(
      SelectedPatientByInstance(_patient),
    );
    await tester.pumpAndSettle();

    // 25 kg at 9 months against a 7.5 kg median is z = ln(3.33) = 1.20.
    await _enterMeasurements(tester, weight: '25');
    await _tapCalculate(tester);

    expect(find.text('VIGILAR'), findsNWidgets(2));
    expect(find.text('ALERTA'), findsNothing);
    expect(find.textContaining('Z  +1.20'), findsOneWidget);
  });

  testWidgets('an unregistered patient is asked for birth date and sex', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar Paciente...'),
      'Paciente Sin Registro',
    );
    await _enterMeasurements(tester);
    await _tapCalculate(tester);

    expect(find.byType(PatientProfileSheet), findsOneWidget);
    expect(find.text('Datos del paciente'), findsOneWidget);
    expect(find.text('Paciente Sin Registro'), findsOneWidget);
    expect(
      getIt<MeasurementViewModel>().hasResult,
      isFalse,
      reason: 'no percentile can be computed before the profile is known',
    );
  });

  testWidgets('the profile sheet blocks the calculation until it is complete', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar Paciente...'),
      'Paciente Sin Registro',
    );
    await _enterMeasurements(tester);
    await _tapCalculate(tester);

    // Neither value yet.
    await tester.tap(_inSheet(find.text('Calcular percentiles')));
    await tester.pumpAndSettle();
    expect(find.text('Selecciona la fecha de nacimiento.'), findsOneWidget);

    // A birth date alone is not enough: the sex must never be guessed.
    await _pickBirthDate(tester, monthsBack: 9);
    await tester.tap(_inSheet(find.text('Calcular percentiles')));
    await tester.pumpAndSettle();
    expect(find.text('Selecciona el sexo del paciente.'), findsOneWidget);

    expect(find.text('RESULTADOS'), findsWidgets);
    expect(getIt<MeasurementViewModel>().hasResult, isFalse);
  });

  testWidgets('confirming the profile calculates and opens the results', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar Paciente...'),
      'Paciente Sin Registro',
    );
    await _enterMeasurements(tester);
    await _tapCalculate(tester);

    await _pickBirthDate(tester, monthsBack: 9);
    await tester.tap(find.text('Masculino'));
    await tester.pump();
    await tester.tap(_inSheet(find.text('Calcular percentiles')));
    await tester.pumpAndSettle();

    final result = getIt<MeasurementViewModel>().result;

    expect(find.byType(PatientProfileSheet), findsNothing);
    expect(find.text('RESULTADOS'), findsWidgets);
    expect(find.text('Paciente Sin Registro'), findsOneWidget);
    expect(result, isNotNull);
    expect(result!.profile.sex, Sex.male);
    expect(
      result.profile.months,
      closeTo(
        Age.fromDates(
          birthDate: _birthDateMonthsAgo(9),
          measurementDate: DateTime.now(),
        ).months,
        0.001,
      ),
      reason: 'the age is derived from the birth date, never typed',
    );
    expect(find.text('PESO / EDAD'), findsOneWidget);
    expect(
      find.text('7.2 kg'),
      findsOneWidget,
      reason: 'the percentile of the weight was computed and published',
    );
  });

  testWidgets('dismissing the sheet leaves the professional on MEDIR', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar Paciente...'),
      'Paciente Sin Registro',
    );
    await _enterMeasurements(tester);
    await _tapCalculate(tester);

    await tester.tap(_inSheet(find.text('Cancelar')));
    await tester.pumpAndSettle();

    expect(find.byType(PatientProfileSheet), findsNothing);
    expect(getIt<MeasurementViewModel>().requiresProfile, isTrue);
    expect(getIt<MeasurementViewModel>().hasResult, isFalse);
    expect(find.text('PESO'), findsOneWidget);
  });

  testWidgets('the birth date picker is bounded to the WHO coverage', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar Paciente...'),
      'Paciente Sin Registro',
    );
    await _enterMeasurements(tester);
    await _tapCalculate(tester);

    // Two months past the oldest covered age: every day of that month is
    // outside the coverage, so none of them can be selected.
    await _openBirthDatePicker(tester);
    await _goBackMonths(tester, PatientProfile.maxMonths.toInt() + 2);
    await _selectDay(tester, 10);
    await tester.pumpAndSettle();

    expect(
      find.byType(CalendarDatePicker),
      findsNothing,
      reason: 'the picker closes on the initial date, not on a disabled one',
    );

    await tester.tap(find.text('Femenino'));
    await tester.pump();
    await tester.tap(_inSheet(find.text('Calcular percentiles')));
    await tester.pumpAndSettle();

    final result = getIt<MeasurementViewModel>().result;

    expect(result, isNotNull);
    expect(
      result!.profile.months,
      lessThan(1),
      reason: 'the disabled date was ignored, so the child is a newborn',
    );
  });

  testWidgets('an invalid round never reaches the WHO calculation', (
    tester,
  ) async {
    await pumpApp(tester);

    getIt<MeasurementViewModel>().selectPatient(
      SelectedPatientByInstance(_patient),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, '0.0'), '');
    await tester.enterText(find.widgetWithText(TextField, '0'), '68');
    await tester.pump();
    await _tapCalculate(tester);

    expect(find.text('Ingresa un peso válido.'), findsOneWidget);
    expect(
      getIt<MeasurementViewModel>().hasResult,
      isFalse,
      reason: 'an invalid round must not publish a result',
    );
    expect(getIt<MeasurementViewModel>().lastValidation, isNotNull);
  });
}
