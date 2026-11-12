import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/presentation/models/z_score_reference_band.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/z_score_reference_card.dart';

Future<void> _pumpCard(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 360, child: const ZScoreReferenceCard()),
        ),
      ),
    ),
  );
}

/// The widget of one band, keyed by the interval it names.
Finder _segment(String rangeLabel) =>
    find.byKey(ValueKey('zscore-$rangeLabel'));

const _ranges = ['< -2', '-2 a -1', '-1 a +1', '+1 a +2', '> +2'];

/// The fill a segment reports, composited over the white card it is painted on.
Color _effectiveFill(WidgetTester tester, String range) {
  final container = tester.widget<Container>(_segment(range));
  final fill = (container.decoration! as BoxDecoration).color!;
  return Color.alphaBlend(fill, Colors.white);
}

void main() {
  testWidgets('prints the title, the five intervals and each interval word', (
    tester,
  ) async {
    await _pumpCard(tester);

    expect(find.text('REFERENCIA Z-SCORE OMS'), findsOneWidget);
    for (final range in _ranges) {
      expect(find.text(range), findsOneWidget);
    }

    expect(find.text('Bajo'), findsOneWidget);
    expect(find.text('Vigilar'), findsNWidgets(2));
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Alto'), findsOneWidget);
  });

  testWidgets('shares the available width between five equal segments', (
    tester,
  ) async {
    await _pumpCard(tester);

    final widths = {
      for (final range in _ranges) tester.getSize(_segment(range)).width,
    };

    expect(widths, hasLength(1));
    expect(widths.single, greaterThan(0));
  });

  testWidgets('paints each band as a tint of its GrowthStatus palette colour', (
    tester,
  ) async {
    await _pumpCard(tester);

    for (final band in ZScoreReferenceBand.all) {
      final container = tester.widget<Container>(_segment(band.rangeLabel));
      final fill = (container.decoration! as BoxDecoration).color!;
      expect(fill, band.status.color.withValues(alpha: 0.08));
    }

    final fills = {
      for (final band in ZScoreReferenceBand.all)
        _effectiveFill(tester, band.rangeLabel),
    };

    // Bajo, Vigilar and Normal must be three different bodies of ink.
    expect(fills, hasLength(3));
  });

  testWidgets('clears the 4.5:1 AA contrast its small type asks of, per band', (
    tester,
  ) async {
    await _pumpCard(tester);

    for (final band in ZScoreReferenceBand.all) {
      final background = _effectiveFill(
        tester,
        band.rangeLabel,
      ).computeLuminance();
      final ink = tester
          .widget<Text>(
            find.descendant(
              of: _segment(band.rangeLabel),
              matching: find.text(band.label),
            ),
          )
          .style!
          .color!
          .computeLuminance();

      final contrast = (background + 0.05) / (ink + 0.05);

      expect(
        contrast,
        greaterThanOrEqualTo(4.5),
        reason: 'the ${band.rangeLabel} band must keep ${band.label} legible',
      );
    }
  });

  testWidgets('is informative: no control sits inside the card', (
    tester,
  ) async {
    await _pumpCard(tester);

    expect(
      find.descendant(
        of: find.byType(ZScoreReferenceCard),
        matching: find.byWidgetPredicate(
          (widget) => widget is InkWell || widget is GestureDetector,
        ),
      ),
      findsNothing,
    );
  });
}
