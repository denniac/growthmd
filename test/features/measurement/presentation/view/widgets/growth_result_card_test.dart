import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';

const _normal = Color(0xFF08A850);
const _watch = Color(0xFFE28A00);
const _alert = Color(0xFFED1C24);

/// A card as the mapper hands it over, built directly so this suite pins the
/// card and not the mapper.
GrowthResultPresentation _card({
  GrowthStatus status = GrowthStatus.watch,
  String indicatorLabel = 'PESO / EDAD',
  String valueLabel = '9',
  String unitLabel = 'kg',
  String zScoreLabel = '−1.97',
  String percentileValue = '2',
  String medianValue = '9.1 kg',
}) => GrowthResultPresentation(
  indicator: GrowthIndicator.weightForAge,
  indicatorLabel: indicatorLabel,
  valueLabel: valueLabel,
  unitLabel: unitLabel,
  zScoreLabel: zScoreLabel,
  percentileCaption: 'Percentil',
  percentileValue: percentileValue,
  medianCaption: 'Mediana OMS',
  medianValue: medianValue,
  referencePosition: 9,
  referenceUnit: 'meses',
  status: status,
);

/// A phone-width surface with the results list's own horizontal padding, so
/// the card is measured in the room it actually has.
Future<void> _pumpCard(
  WidgetTester tester,
  GrowthResultPresentation card, {
  double width = 360,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GrowthResultCard(result: card),
        ),
      ),
    ),
  );
}

Finder _withinCard(Finder matching) =>
    find.descendant(of: find.byType(GrowthResultCard), matching: matching);

/// The card body is the only clipped box in the card, and it is the one the
/// mockup dimensions describe.
Size _cardBox(WidgetTester tester) =>
    tester.getSize(_withinCard(find.byType(ClipRRect)));

/// The 1px outline. Only the card outlines anything, so it is the only
/// decoration carrying a border.
BoxDecoration _outline(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(_withinCard(find.byType(DecoratedBox)))
    .map((box) => box.decoration)
    .whereType<BoxDecoration>()
    .singleWhere((decoration) => decoration.border != null);

/// The status bar on the left edge.
ColoredBox _statusBar(WidgetTester tester) =>
    tester.widget<ColoredBox>(_withinCard(find.byType(ColoredBox)));

/// The badge is the only box on the card that centres its own child, which is
/// what keeps its height fixed.
Container _badge(WidgetTester tester, String label) => tester.widget<Container>(
  find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate(
      (widget) => widget is Container && widget.alignment == Alignment.center,
    ),
  ),
);

/// The z-score line, prefix and number in one text, so the two styles can be
/// checked against each other.
TextSpan _zScoreSpan(WidgetTester tester) {
  final text = tester.widget<Text>(
    find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          widget.textSpan?.toPlainText().startsWith('Z') == true,
    ),
  );

  return text.textSpan! as TextSpan;
}

/// The row the value and the z-score are laid out in together, found from the
/// value it prints.
///
/// This is the row the mockup describes as one line, and reading its own
/// cross-axis alignment is how the sharing of a baseline is pinned: a baseline
/// cannot be read back from a laid-out paragraph (`getDistanceToBaseline` is
/// `@protected` and only answers during layout), so the mechanism is asserted
/// instead of the number it produces.
Row _valueLine(WidgetTester tester, {String value = '9 kg'}) =>
    tester.widget<Row>(
      find
          .ancestor(
            of: find.text(value, findRichText: true),
            matching: find.byType(Row),
          )
          .first,
    );

/// The z-score text for [value], however many spaces or thin spaces separate
/// the prefix from the number: the separator is a layout decision, and pinning
/// it here would make the finder fail the next time it is tuned.
Finder _zScore(String value) =>
    find.textContaining(RegExp('^Z\\s+$value\$'), findRichText: true);

/// The median or percentile caption as a span, so its colours can be read.
TextSpan _captionSpan(WidgetTester tester) =>
    tester
            .widget<Text>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Text &&
                    widget.textSpan?.toPlainText().startsWith('Mediana OMS') ==
                        true,
              ),
            )
            .textSpan!
        as TextSpan;

/// The WCAG 2.x relative luminance contrast ratio of [color] against
/// [against], so the assertions read a ratio a reader needs rather than a
/// literal hex that would keep passing after someone lightened it back.
double _contrast(Color color, Color against) {
  final foreground = color.computeLuminance();
  final background = against.computeLuminance();
  final lighter = foreground > background ? foreground : background;
  final darker = foreground > background ? background : foreground;

  return (lighter + 0.05) / (darker + 0.05);
}

/// The perceptual lightness of [color] in HSL, the scale the status palette
/// shifts its tints on.
double _lightnessOf(Color color) => HSLColor.fromColor(color).lightness;

/// The header row: the indicator name and the status badge.
Row _headerLine(WidgetTester tester, {String label = 'PESO / EDAD'}) =>
    tester.widget<Row>(
      find.ancestor(of: find.text(label), matching: find.byType(Row)).first,
    );

void main() {
  group('content', () {
    testWidgets('reports the indicator, the value, the z-score and the '
        'percentile', (tester) async {
      await _pumpCard(tester, _card());

      expect(find.text('PESO / EDAD'), findsOneWidget);
      expect(find.text('VIGILAR'), findsOneWidget);
      expect(find.text('9 kg', findRichText: true), findsOneWidget);
      expect(_zScore('−1.97'), findsOneWidget);
      expect(
        find.text('Percentil 2', findRichText: true),
        findsOneWidget,
        reason: 'the percentile reads under the z-score, not beside it',
      );
    });

    testWidgets('reads the value and the z-score on one baseline, with the '
        'median and the percentile under them', (tester) async {
      await _pumpCard(tester, _card());

      final line = _valueLine(tester);

      expect(
        line.crossAxisAlignment,
        CrossAxisAlignment.baseline,
        reason:
            'the value and the z-score are the two numbers a reader compares, '
            'so centring them against each other would leave the 27px value '
            'visibly lower than the 22px z-score beside it',
      );
      expect(line.textBaseline, TextBaseline.alphabetic);
      expect(
        find.descendant(
          of: find.byWidget(line),
          matching: find.text('9 kg', findRichText: true),
        ),
        findsOneWidget,
        reason:
            'the value shares the line, it is not stacked above the z-score',
      );

      expect(
        find.text('Mediana OMS 9.1 kg', findRichText: true),
        findsOneWidget,
        reason: 'the median is read under the value it was scored against',
      );
      expect(
        find.text('Percentil 2', findRichText: true),
        findsOneWidget,
        reason: 'the percentile reads under the z-score, not beside it',
      );
      expect(
        tester
            .getTopLeft(find.text('Mediana OMS 9.1 kg', findRichText: true))
            .dy,
        greaterThan(
          tester.getTopLeft(find.text('9 kg', findRichText: true)).dy,
        ),
        reason: 'the median is a second row, not beside the value',
      );
    });

    testWidgets('leaves the reference out, it is told once on the patient card', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      expect(
        find.textContaining('Referencia'),
        findsNothing,
        reason:
            'AC-013: the reference has to be shown, but it is one fact for the '
            'whole round, so the patient card carries it and not eight cards',
      );
    });

    testWidgets('works for any indicator without a card of its own', (
      tester,
    ) async {
      await _pumpCard(
        tester,
        _card(
          status: GrowthStatus.alert,
          indicatorLabel: 'PERÍMETRO CEFÁLICO / EDAD',
          valueLabel: '24',
          unitLabel: 'cm',
          zScoreLabel: '−17.36',
          percentileValue: '<1',
        ),
      );

      expect(find.text('PERÍMETRO CEFÁLICO / EDAD'), findsOneWidget);
      expect(find.text('ALERTA'), findsOneWidget);
      expect(find.text('24 cm', findRichText: true), findsOneWidget);
      expect(_zScore('−17.36'), findsOneWidget);
      expect(find.text('Percentil <1', findRichText: true), findsOneWidget);
    });
  });

  group('typography', () {
    testWidgets('tracks the status badge out, its uppercase letters closed on '
        'each other at 9px', (tester) async {
      await _pumpCard(tester, _card(status: GrowthStatus.normal));

      final badge = tester.widget<Text>(find.text('NORMAL'));

      expect(badge.style!.letterSpacing, greaterThan(0));
    });

    testWidgets('prints the provenance captions in the muted grey, dark enough '
        'to read at 9px on the white card', (tester) async {
      await _pumpCard(tester, _card());

      final spans = _captionSpan(tester).children!.cast<TextSpan>();

      for (final span in spans) {
        expect(
          _contrast(span.style!.color!, Colors.white),
          greaterThanOrEqualTo(4.5),
          reason:
              'a 9px glyph has little ink to antialias, so it reads as blur '
              'long before it reads as light: the lighter grey the mockup '
              'called for only reached 2.45:1 here',
        );
      }
    });
  });

  group('geometry', () {
    testWidgets('sets no gap between the header and the value block, whatever '
        'the value below them had to make room for', (tester) async {
      Future<double> gap({
        String label = 'PESO / EDAD',
        String value = '9 kg',
      }) async {
        final header = find.byWidget(_headerLine(tester, label: label));
        final line = find.byWidget(_valueLine(tester, value: value));

        return tester.getTopLeft(line).dy - tester.getBottomLeft(header).dy;
      }

      await _pumpCard(tester, _card());
      final narrow = await gap();

      // A BMI reading with its unit is the pair a card can least afford, so it
      // is the one that has to leave the gap alone.
      await _pumpCard(
        tester,
        _card(
          indicatorLabel: 'IMC / EDAD',
          valueLabel: '17.33',
          unitLabel: 'kg/m²',
          zScoreLabel: '−17.36',
          percentileValue: '<1',
        ),
        width: 320,
      );
      final wide = await gap(label: 'IMC / EDAD', value: '17.33 kg/m²');

      expect(narrow, 0);
      expect(
        wide,
        closeTo(narrow, 0.01),
        reason:
            'a leftover gap is not a gap: it made the indicator names of a '
            'column stop lining up from one card to the next',
      );
    });

    testWidgets('is the same height whatever it reports, so the column scans', (
      tester,
    ) async {
      await _pumpCard(tester, _card());
      final weight = _cardBox(tester);

      await _pumpCard(
        tester,
        _card(
          indicatorLabel: 'PLIEGUE SUBESCAPULAR / EDAD',
          valueLabel: '7.5',
          unitLabel: 'mm',
        ),
      );
      final skinfold = _cardBox(tester);

      expect(weight.height, 100);
      expect(skinfold.height, weight.height);
    });

    testWidgets('takes the full width the list gives it', (tester) async {
      await _pumpCard(tester, _card());

      expect(_cardBox(tester).width, 320);
    });

    testWidgets('outlines the card with 1px and a 17px radius', (tester) async {
      await _pumpCard(tester, _card());

      final outline = _outline(tester);
      final border = outline.border! as Border;

      expect(border.top.width, 1);
      expect(
        outline.borderRadius,
        BorderRadius.circular(GrowthResultCard.cornerRadius),
      );
      expect(GrowthResultCard.cornerRadius, 17);
    });

    testWidgets('paints a 4px status bar down the full left edge', (
      tester,
    ) async {
      await _pumpCard(tester, _card(status: GrowthStatus.alert));

      final bar = _withinCard(find.byType(ColoredBox));
      final barSize = tester.getSize(bar);

      expect(GrowthResultCard.statusBarWidth, 4);
      expect(barSize.width, 4);
      expect(barSize.height, 100);
      expect(_statusBar(tester).color, _alert);
      expect(
        tester.getTopLeft(bar).dx -
            tester.getTopLeft(_withinCard(find.byType(ClipRRect))).dx,
        0,
        reason: 'the bar sits on the left edge, it does not indent the content',
      );
    });

    testWidgets('survives the longest name and the widest value on a small '
        'phone', (tester) async {
      await _pumpCard(
        tester,
        _card(
          indicatorLabel: 'PLIEGUE SUBESCAPULAR / EDAD',

          // A BMI reading is the widest pair a card ever prints.
          valueLabel: '17.33',
          unitLabel: 'kg/m²',
          zScoreLabel: '−17.36',
          percentileValue: '<1',
        ),
        width: 320,
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.widget<Text>(find.text('PLIEGUE SUBESCAPULAR / EDAD')).overflow,
        TextOverflow.ellipsis,
        reason: 'a name that cannot fit is truncated, never overflowed',
      );
    });
  });

  group('status', () {
    const cases = {
      GrowthStatus.normal: (_normal, 'NORMAL'),
      GrowthStatus.watch: (_watch, 'VIGILAR'),
      GrowthStatus.alert: (_alert, 'ALERTA'),
    };

    for (final entry in cases.entries) {
      testWidgets('${entry.key.name} drives the outline, the bar, the badge '
          'and the z-score from one palette', (tester) async {
        final (color, label) = entry.value;
        final status = entry.key;

        await _pumpCard(tester, _card(status: status));

        expect(
          (_outline(tester).border! as Border).top.color,
          status.outlineColor,
        );
        expect(_statusBar(tester).color, color);
        expect(
          (_badge(tester, label).decoration! as BoxDecoration).color,
          status.badgeColor,
        );

        final zScore = _zScoreSpan(tester).children!;
        expect(zScore.first.style!.color, status.zScoreColor);
        expect(zScore.last.style!.color, status.zScoreColor);
        expect(find.text(label), findsOneWidget);
      });
    }

    test('keeps the four colours of a state tied to its own lightness', () {
      // The literals in the palette are the point of the card: a shade derived
      // in build() would return the same answer every time for three states, so
      // these assert the derivation still holds rather than the numbers.
      for (final status in GrowthStatus.values) {
        final base = status.color;

        expect(
          _lightnessOf(status.outlineColor),
          closeTo(_lightnessOf(base) + 0.1, 0.01),
          reason: 'the outline is the one element lifted off the state colour',
        );
        expect(
          _lightnessOf(status.badgeColor),
          closeTo(_lightnessOf(base) - 0.02, 0.01),
          reason: 'white text on a saturated fill reads hotter than the fill',
        );
        expect(
          _lightnessOf(status.zScoreColor),
          closeTo(_lightnessOf(base) - 0.1, 0.01),
          reason: 'the z-score is the deepest read of the four',
        );
      }
    });

    test('gives every state four colours of its own, none shared', () {
      final palettes = GrowthStatus.values
          .map(
            (status) => [
              status.color,
              status.outlineColor,
              status.badgeColor,
              status.zScoreColor,
            ],
          )
          .toList();

      expect(palettes.toSet().length, palettes.length);
      expect(palettes.expand((palette) => palette).toSet().length, 12);
    });
  });
}
