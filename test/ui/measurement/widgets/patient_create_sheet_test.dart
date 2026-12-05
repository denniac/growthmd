import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_create_sheet.dart';

void main() {
  testWidgets('requires a numeric NUIP when registering a patient', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PatientCreateSheet())),
    );

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    expect(find.text('NUIP DEL NIÑO'), findsOneWidget);

    await tester.enterText(fields.first, 'Ana Ruiz');
    await tester.tap(find.text('Registrar paciente →'));
    await tester.pump();

    expect(find.text('Ingresa el NUIP del paciente.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('patient_nuip_field')),
      '00123abc',
    );
    await tester.pump();

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('patient_nuip_field')))
          .controller!
          .text,
      '00123',
    );
  });
}
