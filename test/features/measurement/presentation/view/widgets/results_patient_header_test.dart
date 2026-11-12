import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/results_patient_header.dart';

/// The header as the results page builds it, over a 442px surface: the width the
/// mockup was measured at, so the geometry asserted here is the geometry a
/// designer signed off on.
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

/// The filled box of a given colour and radius, so the tests assert the surface
/// a reader sees rather than the private widget that happens to paint it. The
/// badge and the patient card wear the same translucent wash now, so the corner
/// radius is what tells the two apart.
Finder _surface(Color color, {required double radius}) =>
    find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).color == color &&
          (widget.decoration! as BoxDecoration).borderRadius ==
              BorderRadius.circular(radius),
      description: 'the $radius-radius $color surface',
    );

/// The wash both surfaces share, taken from the badge itself.
final _washColor = Colors.white.withValues(alpha: 0.14);

Finder _card() => _surface(_washColor, radius: 10);

Finder _badge() => _surface(_washColor, radius: 8);

void main() {
  testWidgets('is the band the mockup measures, and not one pixel taller', (
    tester,
  ) async {
    await _pumpHeader(tester);

    final band = tester.getSize(find.byType(ResultsPatientHeader));

    expect(band.height, 138);
    expect(band.width, 442);
  });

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
    final context = tester.element(find.byType(ResultsPatientHeader));

    expect(bandColor, material3Theme.colorScheme.primary);
    expect(ResultsPatientHeader.backgroundColorOf(context), bandColor);

    await tester.pumpWidget(
      MaterialApp(
        theme: material3Theme,
        home: Scaffold(
          appBar: CustomAppBar(
            subtitle: 'Fundación Santa Fé - Pediatría',
            title: 'Percentiles OMS',
            badgeText: '0–60 meses',
          ),
        ),
      ),
    );

    expect(
      tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
      bandColor,
      reason:
          'the band and the other headers must not be two near-identical '
          'teals',
    );
  });

  testWidgets('has the patient card 73px down, 410 wide and 50 tall', (
    tester,
  ) async {
    await _pumpHeader(tester);

    final card = tester.getRect(_card());

    expect(card.top, 73);
    expect(card.left, 16, reason: 'the band margin matches CustomAppBar');
    expect(card.width, 410);
    expect(card.height, 50);

    final decoration =
        tester.widget<Container>(_card()).decoration! as BoxDecoration;

    expect(decoration.borderRadius, BorderRadius.circular(10));
  });

  testWidgets('prints the name at 14px w600 inside a 12px margin', (
    tester,
  ) async {
    await _pumpHeader(tester);

    final name = tester.getRect(find.text('Paciente'));
    final style = tester.widget<Text>(find.text('Paciente')).style!;

    expect(name.left, 28);
    expect(name.top, 82);
    expect(name.height, 14);
    expect(style.fontSize, 14);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.color, Colors.white);
  });

  testWidgets('prints the sex and the age under the name at 10px w400', (
    tester,
  ) async {
    await _pumpHeader(tester);

    final demographics = tester.getRect(find.text('Masculino · 24 meses'));
    final style = tester.widget<Text>(find.text('Masculino · 24 meses')).style!;

    expect(demographics.left, 28);
    expect(demographics.top, 101);
    expect(demographics.height, 10);
    expect(style.fontSize, 10);
    expect(style.fontWeight, FontWeight.w400);
    expect(style.color, const Color(0xFFD4E5E9));
  });

  testWidgets('prints the institution and the title exactly as CustomAppBar', (
    tester,
  ) async {
    await _pumpHeader(tester);

    final institution = find.text('FUNDACIÓN SANTA FÉ - PEDIATRÍA');
    final institutionStyle = tester.widget<Text>(institution).style!;
    final title = find.text('Percentiles OMS');
    final titleStyle = tester.widget<Text>(title).style!;

    expect(tester.getRect(institution).top, 17);
    expect(tester.getRect(institution).left, 16);
    expect(institutionStyle, CustomAppBar.subtitleStyle);

    expect(tester.getRect(title).top, 34);
    expect(tester.getRect(title).left, 16);
    expect(titleStyle, CustomAppBar.titleStyle);
  });

  testWidgets('places the badge exactly where CustomAppBar places it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(442, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: material3Theme,
        home: Scaffold(
          appBar: CustomAppBar(
            subtitle: 'Fundación Santa Fé - Pediatría',
            title: 'Percentiles OMS',
            badgeText: '0–60 meses',
          ),
        ),
      ),
    );
    final appBarBadge = tester.getRect(_badge());
    final appBarSubtitle = tester.getRect(
      find.text('FUNDACIÓN SANTA FÉ - PEDIATRÍA'),
    );
    final appBarTitle = tester.getRect(find.text('Percentiles OMS'));

    await _pumpHeader(tester);

    expect(tester.getRect(_badge()), appBarBadge);
    expect(
      tester.getRect(find.text('FUNDACIÓN SANTA FÉ - PEDIATRÍA')).top,
      appBarSubtitle.top,
    );
    expect(tester.getRect(find.text('Percentiles OMS')).top, appBarTitle.top);
  });

  testWidgets('badges the WHO coverage exactly as CustomAppBar', (
    tester,
  ) async {
    await _pumpHeader(tester);

    final badge = tester.getRect(_badge());
    final container = tester.widget<Container>(_badge());
    final label = tester.widget<Text>(find.text('0–60 meses'));

    expect(badge.top, 34);
    expect(badge.right, 426);
    expect(container.padding, CustomAppBar.badgePadding);
    expect(container.decoration, CustomAppBar.badgeDecoration);
    expect(label.style, CustomAppBar.badgeTextStyle);
  });

  testWidgets('says the coverage once, not a reference under every card', (
    tester,
  ) async {
    await _pumpHeader(tester);

    expect(find.text('0–60 meses'), findsOneWidget);
    expect(find.textContaining('Referencia OMS'), findsNothing);
  });

  testWidgets('prints a clinical status nowhere, because it has none yet', (
    tester,
  ) async {
    await _pumpHeader(tester);

    expect(find.text('ALERTA'), findsNothing);
    expect(find.text('VIGILAR'), findsNothing);
    expect(find.text('NORMAL'), findsNothing);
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

    expect(find.text(name), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text(name)).height,
      14,
      reason: 'a second line would push the band past its fixed height',
    );
  });
}
