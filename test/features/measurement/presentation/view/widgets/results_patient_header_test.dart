import 'package:growthmd/core/ui/theme/android_theme.dart';
import 'package:growthmd/core/ui/widgets/custom_app_bar.dart';
import 'package:growthmd/core/ui/widgets/custom_scaffold.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/results_patient_header.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpHeader(
  WidgetTester tester, {
  double width = 442,
  ResultsPatientHeaderPresentation? header,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: material3Theme,
      home: Scaffold(
        body: ResultsPatientHeader(
          header:
              header ??
              const ResultsPatientHeaderPresentation(
                patientName: 'Paciente',
                sexLabel: 'Masculino',
                ageLabel: '24 meses',
                referenceLabel: '0–60 meses',
              ),
        ),
      ),
    ),
  );
}

Finder _patientCard() => find.byWidgetPredicate(
  (widget) =>
      widget is Container &&
      widget.decoration is BoxDecoration &&
      (widget.decoration! as BoxDecoration).color ==
          CustomAppBar.badgeFillColor &&
      (widget.decoration! as BoxDecoration).borderRadius ==
          BorderRadius.circular(10),
  description: 'the translucent patient card inside ResultsPatientHeader',
);

void main() {
  testWidgets('fills with the exact background CustomAppBar fills with', (
    tester,
  ) async {
    await _pumpHeader(tester);

    final bandColor = tester
        .widget<Container>(
          find
              .descendant(
                of: find.byType(ResultsPatientHeader),
                matching: find.byType(Container),
              )
              .first,
        )
        .color;

    expect(bandColor, material3Theme.colorScheme.primary);

    await tester.pumpWidget(
      MaterialApp(
        theme: material3Theme,
        home: const CustomScaffold(body: SizedBox.shrink()),
      ),
    );

    expect(
      tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
      bandColor,
      reason:
          'the patient header strip and CustomAppBar must share one teal, not '
          'two near-identical ones',
    );
  });

  testWidgets('insets the translucent patient card with 16px side margins', (
    tester,
  ) async {
    await _pumpHeader(tester);

    final strip = tester.getRect(find.byType(ResultsPatientHeader));
    final card = tester.getRect(_patientCard());

    expect(strip.width, 442);
    expect(card.left, 16);
    expect(strip.right - card.right, 16);
    expect(strip.bottom - card.bottom, 15);
  });

  testWidgets('prints the name at 14px w600 white and demographics at 10px', (
    tester,
  ) async {
    await _pumpHeader(tester);

    final name = tester.getRect(find.text('Paciente'));
    final nameStyle = tester.widget<Text>(find.text('Paciente')).style!;
    final demographics = tester.getRect(find.text('Masculino · 24 meses'));
    final demographicsStyle = tester
        .widget<Text>(find.text('Masculino · 24 meses'))
        .style!;

    expect(nameStyle.fontSize, 14);
    expect(nameStyle.fontWeight, FontWeight.w600);
    expect(nameStyle.color, Colors.white);

    expect(demographics.top, greaterThan(name.bottom));
    expect(demographicsStyle.fontSize, 10);
    expect(demographicsStyle.fontWeight, FontWeight.w400);
    expect(demographicsStyle.color, const Color(0xFFD4E5E9));
  });

  testWidgets('prints no clinical status badge on the patient header', (
    tester,
  ) async {
    await _pumpHeader(tester);

    expect(find.text('ALERTA'), findsNothing);
    expect(find.text('VIGILAR'), findsNothing);
    expect(find.text('NORMAL'), findsNothing);
    expect(find.textContaining('Referencia OMS'), findsNothing);
  });

  testWidgets('reads whatever the mapper produced for a real round', (
    tester,
  ) async {
    await _pumpHeader(
      tester,
      header: const ResultsPatientHeaderPresentation(
        patientName: 'Emilia Valentina Rodríguez Gómez',
        sexLabel: 'Femenino',
        ageLabel: '9 meses 13 días',
        referenceLabel: '0–60 meses',
      ),
    );

    expect(find.text('Emilia Valentina Rodríguez Gómez'), findsOneWidget);
    expect(find.text('Femenino · 9 meses 13 días'), findsOneWidget);
  });

  testWidgets('ellipsises a name too long for the card instead of wrapping', (
    tester,
  ) async {
    const name = 'Emilia Valentina Rodríguez Gómez de los Santos';

    await _pumpHeader(
      tester,
      width: 260,
      header: const ResultsPatientHeaderPresentation(
        patientName: name,
        sexLabel: 'Femenino',
        ageLabel: '9 meses 13 días',
        referenceLabel: '0–60 meses',
      ),
    );

    final widget = tester.widget<Text>(find.text(name));

    expect(tester.takeException(), isNull);
    expect(widget.maxLines, 1);
    expect(widget.overflow, TextOverflow.ellipsis);
  });
}
