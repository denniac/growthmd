import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/ui/measurement/widgets/patient_create_sheet.dart';

void main() {
  testWidgets(
    'collects name, birth date and sex without a NUIP field when registering',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: PatientCreateSheet())),
      );

      final fields = find.byType(TextField);
      expect(fields, findsOneWidget);
      expect(find.text('NUIP DEL NIÑO'), findsNothing);
      expect(find.byKey(const Key('patient_nuip_field')), findsNothing);

      await tester.tap(find.text('Registrar paciente →'));
      await tester.pump();
      expect(find.text('Ingresa el nombre del paciente.'), findsOneWidget);

      await tester.enterText(fields.first, 'Ana Ruiz');
      await tester.tap(find.text('Registrar paciente →'));
      await tester.pump();

      expect(find.text('Selecciona la fecha de nacimiento.'), findsOneWidget);
    },
  );
}
