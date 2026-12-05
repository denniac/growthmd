import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/core/di/injection.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/application/result_report.dart';
import 'package:growthmd/features/measurement/application/result_share_service.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/application/measurement_repository.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurement_record.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/view/measurement_page.dart';
import 'package:growthmd/features/measurement/presentation/view/results_page.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/measurement_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_create_sheet.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_profile_sheet.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/results_patient_header.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/share_result_sheet.dart';
import 'package:growthmd/core/ui/widgets/custom_scaffold.dart';
import 'package:growthmd/core/ui/widgets/user_profile_badge.dart';
import 'package:growthmd/core/ui/widgets/user_profile_drawer.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/growth_chart_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/result_share_viewmodel.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/features/patient/presentation/viewmodel/patient_viewmodel.dart';
import 'package:growthmd/features/profile/adapter/profile_local_device_repository.dart';
import 'package:growthmd/features/profile/application/profile_photo_picker.dart';
import 'package:growthmd/features/profile/presentation/view/widgets/edit_profile_sheet.dart';
import 'package:growthmd/features/profile/presentation/viewmodel/profile_viewmodel.dart';
import 'package:growthmd/main.dart';

import 'support/fake_local_store.dart';
import 'support/fake_who_standard_repository.dart';

class _FakePhotoPicker implements ProfilePhotoPicker {
  @override
  Future<String?> pickAndPersistPhoto(ProfilePhotoSource source) async => null;

  @override
  Future<void> deletePhoto(String path) async {}
}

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

final _patient = Patient(
  id: 1000000001,
  fullName: 'Ana Ruiz',
  birthDate: DateTime.utc(2024, 3, 1),
  sex: Sex.female,
);

class _FakePatientRepository implements PatientRepository {
  final List<Patient> _patients = [_patient];
  int _nextId = 1000000002;

  @override
  Future<Patient> getPatient(int id) =>
      throw UnimplementedError('not used here');

  @override
  Future<List<Patient>> getPatients() async => List.unmodifiable(_patients);

  @override
  Future<Patient> createPatient({
    required String fullName,
    required String nuip,
    required DateTime birthDate,
    required Sex sex,
  }) async {
    final patient = Patient(
      id: _nextId++,
      fullName: fullName,
      nuip: nuip,
      birthDate: birthDate,
      sex: sex,
    );

    _patients.add(patient);

    return patient;
  }
}

class _FakeMeasurementRepository implements MeasurementRepository {
  final List<MeasurementRecord> _records = [];
  int _nextId = 1;

  @override
  Future<MeasurementRecord> save({
    required int patientId,
    required Measurements measurements,
    required GrowthResult result,
  }) async {
    final record = MeasurementRecord(
      id: 'record-${_nextId++}',
      patientId: patientId,
      measurements: measurements,
      result: result,
    );

    _records.add(record);

    return record;
  }

  @override
  Future<List<MeasurementRecord>> getAll() async => _records.reversed.toList();

  @override
  Future<List<MeasurementRecord>> getForPatient(int patientId) async =>
      _records.where((record) => record.patientId == patientId).toList();
}

/// The calculate button sits below the fold on the default test surface, so
/// it has to be scrolled into view before it can be tapped.
Future<void> _tapCalculate(WidgetTester tester) async {
  final button = find.text('Calcular percentiles →');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Scoped to the sheet, because the measurement page underneath keeps its own
/// controls in the tree.
Finder _inSheet(Finder matching) =>
    find.descendant(of: find.byType(PatientProfileSheet), matching: matching);

/// Scoped to the result cards, because the z-score key under the chart prints
/// the same words (`Normal`, `Vigilar`) without being a state of the round.
Finder _inCards(Finder matching) =>
    find.descendant(of: find.byType(GrowthResultCard), matching: matching);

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

Future<void> _enterNuip(WidgetTester tester) async {
  await tester.enterText(
    _inSheet(find.byKey(const Key('patient_nuip_field'))),
    '0012345678',
  );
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

    final patientRepository = _FakePatientRepository();
    final measurementRepository = _FakeMeasurementRepository();

    // Registered as singletons so the test can reach the exact instances the
    // provider tree hands to the pages; a factory would mint a second copy.
    getIt.registerSingleton<PatientViewModel>(
      PatientViewModel(patientRepository),
    );
    getIt.registerSingleton<MeasurementViewModel>(
      MeasurementViewModel(
        GrowthCalculator(FakeWhoStandardRepository()),
        patientRepository: patientRepository,
        measurementRepository: measurementRepository,
      ),
    );
    getIt.registerSingleton<GrowthChartViewModel>(
      GrowthChartViewModel(GrowthCurveCalculator(FakeWhoStandardRepository())),
    );
    getIt.registerSingleton<HistoryViewModel>(
      HistoryViewModel(measurementRepository, patientRepository),
    );
    getIt.registerSingleton<ResultShareViewModel>(
      ResultShareViewModel(_FakePdfGenerator(), _FakeShareChannel()),
    );
    getIt.registerSingleton<ProfileViewModel>(
      ProfileViewModel(
        ProfileLocalDeviceRepository(store: FakeLocalStore()),
        _FakePhotoPicker(),
      ),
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
      find.text('Ningún resultado seleccionado.'),
      findsOneWidget,
      reason: 'tapping the tab before calculating must not show a blank page',
    );
  });

  testWidgets('the history tab starts with an explicit empty state', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('HISTORIAL'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.history_outlined), findsOneWidget);
    expect(find.text('Todavía no hay mediciones.'), findsOneWidget);
    expect(find.text('← Nueva medición'), findsOneWidget);

    await tester.tap(find.text('← Nueva medición'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
      0,
      reason: 'Nueva medición from empty history returns to the MEDIR tab',
    );
  });

  testWidgets('the history tab filters saved rounds by patient name', (
    tester,
  ) async {
    await pumpApp(tester);

    // First round for Ana Ruiz.
    getIt<MeasurementViewModel>().selectPatient(
      SelectedPatientByInstance(_patient),
    );
    await tester.pumpAndSettle();
    await _enterMeasurements(tester);
    await _tapCalculate(tester);

    // Return to MEDIR for a second measurement round.
    getIt<MeasurementViewModel>().startNewMeasurement();
    await tester.tap(find.text('MEDIR'));
    await tester.pumpAndSettle();

    final medirScroll = find.descendant(
      of: find.byType(MeasurementPage),
      matching: find.byType(CustomScrollView),
    );
    await tester.drag(medirScroll, const Offset(0, 600));
    await tester.pumpAndSettle();

    // Second round for another registered patient.
    final secondPatient = await getIt<PatientViewModel>().createPatient(
      fullName: 'Sofía Núñez',
      nuip: '0098765432',
      birthDate: _birthDateMonthsAgo(6),
      sex: Sex.female,
    );
    getIt<MeasurementViewModel>().selectPatient(
      SelectedPatientByInstance(secondPatient),
    );
    await tester.pumpAndSettle();
    await _enterMeasurements(tester, weight: '8.1');
    await _tapCalculate(tester);

    await tester.tap(find.text('HISTORIAL'));
    await tester.pumpAndSettle();

    expect(find.text('Ana Ruiz'), findsOneWidget);
    expect(find.text('Sofía Núñez'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('history_name_filter_field')),
      'sofia',
    );
    await tester.pumpAndSettle();

    expect(find.text('Sofía Núñez'), findsOneWidget);
    expect(find.text('Ana Ruiz'), findsNothing);

    await tester.tap(find.byKey(const Key('history_name_filter_clear')));
    await tester.pumpAndSettle();

    expect(find.text('Ana Ruiz'), findsOneWidget);
    expect(find.text('Sofía Núñez'), findsOneWidget);
  });

  testWidgets('a calculated round is saved and listed in the history', (
    tester,
  ) async {
    await pumpApp(tester);

    getIt<MeasurementViewModel>().selectPatient(
      SelectedPatientByInstance(_patient),
    );
    await tester.pumpAndSettle();

    await _enterMeasurements(tester);
    await _tapCalculate(tester);

    await tester.tap(find.text('HISTORIAL'));
    await tester.pumpAndSettle();

    expect(find.text('MEDICIONES RECIENTES'), findsOneWidget);
    expect(find.text('Ana Ruiz'), findsOneWidget);
    expect(find.text('7.2 kg · 68 cm'), findsOneWidget);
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
    expect(find.text('TALLA / EDAD'), findsOneWidget);
    expect(find.text('PESO / ESTATURA'), findsOneWidget);
    expect(find.text('IMC / EDAD'), findsOneWidget);
    expect(_inCards(find.textContaining('7.2 kg')), findsNWidgets(2));

    // Each card prints the measured value, compact percentile (`P65`) and
    // signed z-score on one line, with a NORMAL status badge on the right.
    expect(
      _inCards(find.textContaining(RegExp(r'·\s+P\d+\s+Z\s+[+−]\d\.\d\d$'))),
      findsNWidgets(4),
      reason:
          'the percentile is the compact form, so the measured value, '
          'percentile and z-score share one scannable line',
    );
    expect(
      find.textContaining(RegExp(r'Percentil ')),
      findsNothing,
      reason: 'the compact `P65` replaced the longer `Percentil ` caption',
    );
    expect(_inCards(find.text('NORMAL')), findsNWidgets(4));
    expect(_inCards(find.text('VIGILAR')), findsNothing);
    expect(_inCards(find.text('ALERTA')), findsNothing);

    // The median each value was scored against is not on the card: it belongs
    // to the chart, which reads it off the reference month by month.
    expect(find.textContaining('Mediana'), findsNothing);

    // The WHO coverage the round was read from is stated once, in the app bar.
    // The position each value was scored at is not repeated under every card.
    expect(find.byType(ResultsPatientHeader), findsOneWidget);
    expect(find.text('PERCENTILES OMS (0–5 AÑOS)'), findsOneWidget);
    expect(find.textContaining('Referencia OMS '), findsNothing);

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

    expect(_inCards(find.text('VIGILAR')), findsNWidgets(3));
    expect(_inCards(find.text('ALERTA')), findsNothing);
    expect(find.textContaining(RegExp(r'Z\s\+1\.20$')), findsNWidgets(2));
  });

  testWidgets(
    'posture selector suggests by age, applies ±0.7 cm hint and advanced section works',
    (tester) async {
      await pumpApp(tester);

      // Patient >= 24m suggests De pie, toggling Acostado shows -0.7 cm hint.
      getIt<MeasurementViewModel>().selectPatient(
        SelectedPatientByInstance(_patient),
      );
      await tester.pumpAndSettle();

      final postureSegmented = find.byType(
        SegmentedButton<LengthMeasurementPosition>,
      );
      expect(postureSegmented, findsOneWidget);
      expect(find.text('POSICIÓN DE MEDICIÓN'), findsNothing);
      final tallaCard = find.ancestor(
        of: postureSegmented,
        matching: find.byType(MeasurementCard),
      );
      expect(
        find.descendant(of: tallaCard, matching: find.text('TALLA')),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Acostado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Acostado'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Ajuste OMS aplicado: −0.7 cm (longitud acostado en ≥ 2 años)',
        ),
        findsOneWidget,
      );

      // Expand optional advanced measurements and enter all three.
      final toggle = find.byKey(const Key('advanced_measurements_toggle'));
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(find.text('PERÍMETRO BRAZAL'), findsOneWidget);
      expect(find.text('PLIEGUE TRÍCEPS'), findsOneWidget);
      expect(find.text('PLIEGUE SUBESCAPULAR'), findsOneWidget);

      await _enterMeasurements(tester);
      final optionalInputs = find.widgetWithText(TextField, '—');
      for (final (index, value) in [(1, '14.5'), (2, '8.5'), (3, '6.5')]) {
        await tester.ensureVisible(optionalInputs.at(index));
        await tester.pumpAndSettle();
        await tester.enterText(optionalInputs.at(index), value);
      }
      await tester.pump();

      await _tapCalculate(tester);

      expect(find.text('PERÍMETRO BRAZAL / EDAD'), findsOneWidget);
      expect(find.text('PLIEGUE TRÍCEPS / EDAD'), findsOneWidget);
      expect(find.text('PLIEGUE SUBESCAPULAR / EDAD'), findsOneWidget);
      expect(find.text('PESO / ESTATURA'), findsOneWidget);
    },
  );

  testWidgets('an unregistered patient is asked for NUIP and demographics', (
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
      _inSheet(find.byKey(const Key('patient_nuip_field'))),
      findsOneWidget,
    );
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
    await tester.tap(_inSheet(find.text('Calcular percentiles →')));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa el NUIP del paciente.'), findsOneWidget);

    await _enterNuip(tester);
    await tester.tap(_inSheet(find.text('Calcular percentiles →')));
    await tester.pumpAndSettle();
    expect(find.text('Selecciona la fecha de nacimiento.'), findsOneWidget);

    // A birth date alone is not enough: the sex must never be guessed.
    await _pickBirthDate(tester, monthsBack: 9);
    await tester.tap(_inSheet(find.text('Calcular percentiles →')));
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

    await _enterNuip(tester);
    await _pickBirthDate(tester, monthsBack: 9);
    await tester.tap(find.text('Masculino'));
    await tester.pump();
    await tester.tap(_inSheet(find.text('Calcular percentiles →')));
    await tester.pumpAndSettle();

    final result = getIt<MeasurementViewModel>().result;

    expect(find.byType(PatientProfileSheet), findsNothing);
    expect(find.text('RESULTADOS'), findsWidgets);
    expect(find.text('Paciente Sin Registro'), findsOneWidget);
    expect(result, isNotNull);
    expect(result!.profile.sex, Sex.male);
    expect(
      getIt<PatientViewModel>().patients
          .singleWhere((patient) => patient.fullName == 'Paciente Sin Registro')
          .nuip,
      '0012345678',
    );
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
    expect(find.text('PESO / TALLA'), findsOneWidget);
    expect(
      _inCards(find.textContaining('7.2 kg')),
      findsNWidgets(2),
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

    // Two months past the oldest covered age. The calendar refuses to page that
    // far, so the age that comes back is the bound itself rather than a date
    // the WHO tables have no row for: `PatientProfile.fromBirthDate` would
    // reject anything older, and the round would never reach the calculation.
    await _openBirthDatePicker(tester);
    await _goBackMonths(tester, PatientProfile.maxMonths.toInt() + 2);
    await _selectDay(tester, 10);
    await tester.pumpAndSettle();

    expect(
      find.byType(CalendarDatePicker),
      findsNothing,
      reason: 'the picker accepted the oldest day it offers and closed',
    );

    await tester.tap(find.text('Femenino'));
    await _enterNuip(tester);
    await tester.pump();
    await tester.tap(_inSheet(find.text('Calcular percentiles →')));
    await tester.pumpAndSettle();

    final result = getIt<MeasurementViewModel>().result;

    expect(result, isNotNull);
    expect(
      result!.profile.months,
      lessThanOrEqualTo(PatientProfile.maxMonths),
      reason:
          'the calendar clamps at $PatientProfile.maxMonths months, so no '
          'birth date outside the coverage can be chosen',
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

  testWidgets(
    'Nueva medición returns to a cleared form with the same patient',
    (tester) async {
      await pumpApp(tester);

      getIt<MeasurementViewModel>().selectPatient(
        SelectedPatientByInstance(_patient),
      );
      await tester.pumpAndSettle();

      await _enterMeasurements(tester);
      await _tapCalculate(tester);

      // The action sits under the chart, below the fold of the test surface, so
      // the results scroll view has to be taken down to it.
      final resultsScroll = find.descendant(
        of: find.byType(ResultsPage),
        matching: find.byType(CustomScrollView),
      );
      await tester.drag(resultsScroll, const Offset(0, -600));
      await tester.pumpAndSettle();

      expect(find.text('REFERENCIA Z-SCORE OMS'), findsOneWidget);
      await tester.ensureVisible(find.text('← Nueva medición'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('← Nueva medición'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
        0,
        reason: 'the action returns to the MEDIR tab',
      );
      expect(find.text('REFERENCIA Z-SCORE OMS'), findsNothing);

      // The form kept the scroll offset `_tapCalculate` left it at, so the top
      // has to be brought back before the reset fields can be read.
      final medirScroll = find.descendant(
        of: find.byType(MeasurementPage),
        matching: find.byType(CustomScrollView),
      );
      await tester.drag(medirScroll, const Offset(0, 600));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, '0.0'), findsOneWidget);
      expect(find.widgetWithText(TextField, '0'), findsOneWidget);
      expect(find.widgetWithText(TextField, '7.2'), findsNothing);

      expect(
        getIt<MeasurementViewModel>().result,
        isNull,
        reason: 'a new round must not open on the results of the one before it',
      );
      expect(getIt<MeasurementViewModel>().patient, _patient);
    },
  );

  testWidgets('Compartir resultado opens ShareResultSheet after calculating', (
    tester,
  ) async {
    await pumpApp(tester);

    getIt<MeasurementViewModel>().selectPatient(
      SelectedPatientByInstance(_patient),
    );
    await tester.pumpAndSettle();

    await _enterMeasurements(tester);
    await _tapCalculate(tester);

    final resultsScroll = find.descendant(
      of: find.byType(ResultsPage),
      matching: find.byType(CustomScrollView),
    );
    await tester.drag(resultsScroll, const Offset(0, -800));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Compartir resultado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartir resultado'));
    await tester.pumpAndSettle();

    expect(find.byType(ShareResultSheet), findsOneWidget);
    expect(find.byKey(const Key('share_result_qr_code')), findsOneWidget);
    expect(find.text('Compartir PDF'), findsOneWidget);
  });

  testWidgets('customizing professional profile updates the app bar badge', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byType(UserProfileBadge).first);
    await tester.pumpAndSettle();

    expect(find.text('Profesional sin configurar'), findsOneWidget);

    await tester.tap(find.text('Editar perfil'));
    await tester.pumpAndSettle();

    expect(find.byType(EditProfileSheet), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('profile_name_field')),
      'Camila Torres',
    );
    await tester.enterText(
      find.byKey(const Key('profile_subtitle_field')),
      'Pediatría',
    );
    await tester.tap(find.text('Guardar perfil'));
    await tester.pumpAndSettle();

    expect(find.byType(EditProfileSheet), findsNothing);
    expect(getIt<ProfileViewModel>().profile.fullName, 'Camila Torres');
    expect(getIt<ProfileViewModel>().profile.subtitle, 'Pediatría');
    expect(find.text('CT'), findsWidgets);
  });

  testWidgets('tapping outside an input on MEDIR unfocuses it', (tester) async {
    await pumpApp(tester);

    final weightField = find.widgetWithText(TextField, '0.0');
    await tester.tap(weightField);
    await tester.pump();
    expect(tester.widget<TextField>(weightField).focusNode!.hasFocus, isTrue);

    await tester.tap(find.text('MEDICIONES'));
    await tester.pump();
    expect(tester.widget<TextField>(weightField).focusNode!.hasFocus, isFalse);

    final scrollView = tester.widget<CustomScrollView>(
      find.descendant(
        of: find.byType(MeasurementPage),
        matching: find.byType(CustomScrollView),
      ),
    );
    expect(
      scrollView.keyboardDismissBehavior,
      ScrollViewKeyboardDismissBehavior.onDrag,
    );
  });

  testWidgets(
    'patient autocomplete selects an option and unfocuses on selection or tap outside',
    (tester) async {
      await pumpApp(tester);

      final patientField = find.widgetWithText(TextField, 'Buscar Paciente...');
      await tester.enterText(patientField, 'Ana');
      await tester.pumpAndSettle();

      expect(find.text('Ana Ruiz'), findsOneWidget);
      await tester.tap(find.text('Ana Ruiz'));
      await tester.pumpAndSettle();

      expect(getIt<MeasurementViewModel>().patient, _patient);
      expect(
        tester.widget<TextField>(patientField).focusNode!.hasFocus,
        isFalse,
      );

      await tester.enterText(patientField, 'Ana');
      await tester.pumpAndSettle();
      expect(find.text('Ana Ruiz'), findsOneWidget);
      expect(
        tester.widget<TextField>(patientField).focusNode!.hasFocus,
        isTrue,
      );

      await tester.tap(find.text('NOMBRE DEL PACIENTE'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(patientField).focusNode!.hasFocus,
        isFalse,
      );
      expect(find.text('Ana Ruiz'), findsNothing);
    },
  );

  testWidgets(
    'button tap opens PatientCreateSheet on first tap and tapping outside inside sheet unfocuses',
    (tester) async {
      await pumpApp(tester);

      final weightField = find.widgetWithText(TextField, '0.0');
      await tester.tap(weightField);
      await tester.pump();
      expect(tester.widget<TextField>(weightField).focusNode!.hasFocus, isTrue);

      await tester.tap(find.text('Nuevo paciente'));
      await tester.pumpAndSettle();

      expect(find.byType(PatientCreateSheet), findsOneWidget);
      expect(
        tester.widget<TextField>(weightField).focusNode!.hasFocus,
        isFalse,
      );

      final nuipField = find.descendant(
        of: find.byType(PatientCreateSheet),
        matching: find.byKey(const Key('patient_nuip_field')),
      );
      await tester.tap(nuipField);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus?.hasFocus, isTrue);

      await tester.tap(
        find.descendant(
          of: find.byType(PatientCreateSheet),
          matching: find.text('Nuevo paciente'),
        ),
      );
      await tester.pump();
      expect(
        FocusManager.instance.primaryFocus,
        isNot(
          tester
              .widget<EditableText>(
                find.descendant(
                  of: nuipField,
                  matching: find.byType(EditableText),
                ),
              )
              .focusNode,
        ),
      );
    },
  );

  testWidgets('switching tabs clears focus from active inputs', (tester) async {
    await pumpApp(tester);

    final weightField = find.widgetWithText(TextField, '0.0');
    final weightFocusNode = tester.widget<TextField>(weightField).focusNode!;
    await tester.tap(weightField);
    await tester.pump();
    expect(weightFocusNode.hasFocus, isTrue);

    await tester.tap(find.text('HISTORIAL'));
    await tester.pumpAndSettle();

    expect(weightFocusNode.hasFocus, isFalse);
  });

  testWidgets(
    'profile drawer is shared at the shell level and never stays open across tabs',
    (tester) async {
      await pumpApp(tester);

      expect(find.byType(CustomScaffold), findsOneWidget);
      expect(find.byType(UserProfileBadge), findsOneWidget);
      expect(find.byType(UserProfileDrawer), findsNothing);

      final navBarRect = tester.getRect(find.byType(NavigationBar));

      // Open drawer from MEDIR: it covers the full screen including NavigationBar.
      await tester.tap(find.byType(UserProfileBadge));
      await tester.pumpAndSettle();

      expect(find.byType(UserProfileDrawer), findsOneWidget);
      final drawerRect = tester.getRect(find.byType(UserProfileDrawer));
      expect(drawerRect.bottom, greaterThanOrEqualTo(navBarRect.bottom));

      // Close drawer and switch to HISTORIAL.
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileDrawer), findsNothing);

      await tester.tap(find.text('HISTORIAL'));
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileDrawer), findsNothing);

      // Open and close drawer on HISTORIAL, then switch back to MEDIR.
      await tester.tap(find.byType(UserProfileBadge));
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileDrawer), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileDrawer), findsNothing);

      await tester.tap(find.text('MEDIR'));
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileDrawer), findsNothing);
    },
  );
}
