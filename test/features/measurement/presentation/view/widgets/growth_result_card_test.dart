import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';

import '../../../../../support/real_fonts.dart';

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
  String percentileLabel = 'P2',
}) => GrowthResultPresentation(
  indicator: GrowthIndicator.weightForAge,
  indicatorLabel: indicatorLabel,
  valueLabel: valueLabel,
  unitLabel: unitLabel,
  zScoreLabel: zScoreLabel,
  percentileLabel: percentileLabel,
  status: status,
);

/// A phone-width surface with the results row's own horizontal padding, so the
/// card is measured in the room it actually has.
Future<void> _pumpCard(
  WidgetTester tester,
  GrowthResultPresentation card, {
  double width = 360,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  // The app's own theme, so the levels inherit the family they are painted in
  // instead of the test's: a level measured in one face and painted in another
  // reports the line height of the taller of the two.
  await tester.pumpWidget(
    MaterialApp(
      theme: material3Theme,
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

/// The card is the only box in it that is not a level, so it is the one the
/// mockup dimensions describe.
Size _cardBox(WidgetTester tester) =>
    tester.getSize(find.byType(GrowthResultCard));

Rect _cardRect(WidgetTester tester) =>
    tester.getRect(find.byType(GrowthResultCard));

/// The 1px frame. Only the card outlines anything, so it is the only decoration
/// carrying a border.
BoxDecoration _outline(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(_withinCard(find.byType(DecoratedBox)))
    .map((box) => box.decoration)
    .whereType<BoxDecoration>()
    .singleWhere((decoration) => decoration.border != null);

/// The mark that opens the interpretation: a painted circle, not a glyph.
BoxDecoration _dot(WidgetTester tester) => tester
    .widgetList<Container>(_withinCard(find.byType(Container)))
    .map((box) => box.decoration)
    .whereType<BoxDecoration>()
    .singleWhere((decoration) => decoration.shape == BoxShape.circle);

/// The line that holds the percentile and the z-score together, however many
/// thin spaces separate the two readings: the separator is a layout decision,
/// and pinning it here would make the finder fail the next time it is tuned.
Finder _statistics(String percentile, String zScore) =>
    find.textContaining(RegExp('^$percentile\\s+Z\\s+$zScore\$'));

/// Every style the card paints text with, the rich spans included: a card of
/// four levels has four styles in it and the contrast rule covers all of them.
Iterable<TextStyle> _styles(WidgetTester tester) sync* {
  for (final text in tester.widgetList<Text>(_withinCard(find.byType(Text)))) {
    final span = text.textSpan as TextSpan?;

    if (text.style != null) yield text.style!;

    if (span != null) {
      if (span.style != null) yield span.style!;

      for (final child
          in span.children?.whereType<TextSpan>() ?? const <TextSpan>[]) {
        if (child.style != null) yield child.style!;
      }
    }
  }
}

/// The spans the card prints its two data levels with, the separators between
/// them included: what is copy and what is a number is a question about the
/// span, not about a laid-out paragraph.
Iterable<TextSpan> _spans(WidgetTester tester) sync* {
  for (final text in tester.widgetList<Text>(_withinCard(find.byType(Text)))) {
    final span = text.textSpan as TextSpan?;

    if (span != null) {
      yield* span.children?.whereType<TextSpan>() ?? const <TextSpan>[];
    }
  }
}

/// The style the level found by [text] is read at: the widget style when it is
/// a plain string, and the style of the first run of the span when it is one
/// rich text, which is the run that opens the level.
TextStyle _styleOf(WidgetTester tester, Finder text) {
  final widget = tester.widget<Text>(text);
  final root = widget.textSpan as TextSpan?;

  if (root == null) return widget.style!;

  return root.style ?? (root.children!.first as TextSpan).style!;
}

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

void main() {
  group('content', () {
    testWidgets('prints four levels: the name, the value, the two readings '
        'and the state', (tester) async {
      await _pumpCard(tester, _card());

      expect(find.text('PESO / EDAD'), findsOneWidget);
      expect(find.text('9 kg'), findsOneWidget);
      expect(_statistics('P2', '−1.97'), findsOneWidget);
      expect(find.text('Vigilar'), findsOneWidget);
    });

    testWidgets('keeps the unit attached to the value it belongs to', (
      tester,
    ) async {
      await _pumpCard(tester, _card(valueLabel: '9.5'));

      expect(
        find.text('9.5 kg'),
        findsOneWidget,
        reason:
            'a number and its unit on two lines is a value and a stray word; '
            'as one text they share a baseline and read as one value',
      );
    });

    testWidgets('reads the percentile and the z-score on one line', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      final statistics = _statistics('P2', '−1.97');

      expect(find.text('P2'), findsNothing);
      expect(
        tester.getSize(statistics).height,
        lessThan(tester.getSize(find.text('9 kg')).height),
        reason:
            'the two readings are printed together, so the line they share is '
            'shorter than the value above it rather than taller than it',
      );
    });

    testWidgets(
      'leaves the state below the two readings, not above the value',
      (tester) async {
        await _pumpCard(tester, _card());

        expect(
          tester.getTopLeft(find.text('Vigilar')).dy,
          greaterThan(tester.getTopLeft(_statistics('P2', '−1.97')).dy),
        );
      },
    );

    testWidgets('prints neither the WHO median nor the reference position', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      expect(find.textContaining('Mediana'), findsNothing);
      expect(find.textContaining('Referencia'), findsNothing);
      expect(find.textContaining('LMS'), findsNothing);
      expect(
        find.textContaining('%'),
        findsNothing,
        reason: 'the card is the reading, not the technical record of it',
      );
    });

    testWidgets('works for any indicator without a card of its own', (
      tester,
    ) async {
      await _pumpCard(
        tester,
        _card(
          status: GrowthStatus.alert,
          indicatorLabel: 'P. CEF. / EDAD',
          valueLabel: '24',
          unitLabel: 'cm',
          zScoreLabel: '−17.36',
          percentileLabel: 'P<1',
        ),
      );

      expect(find.text('P. CEF. / EDAD'), findsOneWidget);
      expect(find.text('Alerta'), findsOneWidget);
      expect(find.text('24 cm'), findsOneWidget);
      expect(_statistics('P<1', '−17.36'), findsOneWidget);
    });
  });

  group('typography', () {
    testWidgets('makes the value the largest thing on the card', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      final sizes = _styles(tester).map((style) => style.fontSize).toSet();

      expect(sizes, {12, 13, 24});
      expect(
        _styleOf(tester, find.text('9 kg')).fontWeight,
        FontWeight.w700,
        reason: 'the measured value is the element the reader came for',
      );
    });

    testWidgets('reads the four levels at the sizes the card is built from', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      expect(_styleOf(tester, find.text('PESO / EDAD')).fontSize, 12);
      expect(_styleOf(tester, find.text('Vigilar')).fontSize, 12);
      expect(_styleOf(tester, find.text('9 kg')).fontSize, 24);
      expect(_styleOf(tester, _statistics('P2', '−1.97')).fontSize, 13);
    });

    testWidgets('prints the name w600 and the interpretation w600', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      expect(
        tester.widget<Text>(find.text('PESO / EDAD')).style!.fontWeight,
        FontWeight.w600,
      );
      expect(
        tester.widget<Text>(find.text('Vigilar')).style!.fontWeight,
        FontWeight.w600,
      );
    });

    testWidgets('prints every number in mono, never in the copy face', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      final spans = _spans(tester).toList();

      expect(
        spans.where((span) => span.style!.fontFamily == 'JetBrains Mono'),
        hasLength(3),
        reason:
            'the value, the percentile and the z-score are the three numbers a '
            'professional reads as data',
      );

      final copy = spans
          .where(
            (span) =>
                span.style!.fontFamily == null && span.text!.trim().isNotEmpty,
          )
          .map((span) => span.text!.trim())
          .toList();

      expect(
        copy,
        ['kg', 'Z'],
        reason:
            'the only sans the card prints is the unit and the z-score prefix; '
            'the thin spaces between them are separators, not words',
      );
    });

    testWidgets('prints every level dark enough to read on the white card', (
      tester,
    ) async {
      for (final status in GrowthStatus.values) {
        await _pumpCard(tester, _card(status: status));

        for (final style in _styles(tester)) {
          expect(
            _contrast(style.color!, Colors.white),
            greaterThanOrEqualTo(4.5),
            reason:
                '${status.name} printed a ${style.fontSize}px glyph at '
                '${style.color} on the card: a saturated state colour was made '
                'to sit under white text, not to be read as 12px text on white',
          );
        }
      }
    });
  });

  group('geometry', () {
    testWidgets('is the same height whatever it reports, so the row scans', (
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

      expect(weight.height, GrowthResultCard.height);
      expect(skinfold.height, weight.height);
    });

    testWidgets('holds its four levels inside that height, nothing cut', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      final card = _cardRect(tester);
      final bottom = tester.getBottomLeft(find.text('Vigilar')).dy;

      expect(tester.takeException(), isNull);
      expect(
        card.bottom - bottom,
        greaterThanOrEqualTo(16),
        reason: 'the bottom padding is never eaten by the levels above it',
      );
      expect(
        card.bottom - bottom,
        lessThan(20),
        reason:
            'the height is the sum of the four levels and the three gaps, so a '
            'card much taller than that is a card with a hole in it',
      );
    });

    testWidgets('pads the levels 16 and separates them by 8', (tester) async {
      await _pumpCard(tester, _card());

      final card = _cardRect(tester);
      final levels = [
        find.text('PESO / EDAD'),
        find.text('9 kg'),
        _statistics('P2', '−1.97'),
        find.text('Vigilar'),
      ];

      expect(
        tester.getTopLeft(levels.first).dy - card.top,
        closeTo(16 + GrowthResultCard.borderWidth, 0.01),
        reason:
            '16 of padding inside the frame, and the 1px of frame is measured '
            'from the edge the card is given',
      );

      for (var i = 1; i < levels.length; i++) {
        expect(
          tester.getTopLeft(levels[i]).dy -
              tester.getBottomLeft(levels[i - 1]).dy,
          closeTo(8, 0.01),
          reason:
              'level $i reads as its own block, not as more of the one '
              'above it',
        );
      }
    });

    testWidgets('takes the full width the row gives it', (tester) async {
      await _pumpCard(tester, _card());

      expect(_cardBox(tester).width, 320);
    });

    testWidgets('frames the card with 1px on every edge and a 17px radius', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      final border = _outline(tester).border! as Border;

      expect(
        [
          border.top.width,
          border.bottom.width,
          border.left.width,
          border.right.width,
        ],
        everyElement(1),
        reason:
            'the frame is uniform: a second mark down one edge would give the '
            'same state two voices to scan for',
      );
      expect(
        _outline(tester).borderRadius,
        BorderRadius.circular(GrowthResultCard.cornerRadius),
      );
      expect(GrowthResultCard.cornerRadius, 17);
    });

    testWidgets('paints the state twice at most: the frame and the dot', (
      tester,
    ) async {
      await _pumpCard(tester, _card(status: GrowthStatus.alert));

      expect(
        _withinCard(find.byType(ColoredBox)),
        findsNothing,
        reason:
            'a coloured box down one edge would be the state a second time, and '
            'the frame already says it',
      );

      final decorations = tester
          .widgetList<DecoratedBox>(_withinCard(find.byType(DecoratedBox)))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>();

      expect(
        decorations.where((decoration) => decoration.border != null),
        hasLength(1),
        reason: 'the frame is the only outlined thing on the card',
      );
      expect(
        decorations.where((decoration) => decoration.shape == BoxShape.circle),
        hasLength(1),
        reason: 'the mark beside the interpretation is the only painted shape',
      );
    });

    testWidgets(
      'shrinks a level rather than cutting it when the room is short',
      (tester) async {
        await _pumpCard(
          tester,
          _card(
            indicatorLabel: 'PLIEGUE SUBESCAPULAR / EDAD',

            // A BMI reading is the widest pair a card ever prints.
            valueLabel: '17.33',
            unitLabel: 'kg/m²',
            zScoreLabel: '−17.36',
            percentileLabel: 'P<1',
          ),
          width: 320,
        );

        expect(tester.takeException(), isNull);
        expect(
          tester
              .widget<Text>(find.text('PLIEGUE SUBESCAPULAR / EDAD'))
              .maxLines,
          1,
          reason: 'a name is scaled to fit, never wrapped onto a second line',
        );
      },
    );

    testWidgets('survives the whole row of cards in a phone-width surface', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final cards = [
        _card(valueLabel: '9.5'),
        _card(
          indicatorLabel: 'TALLA / EDAD',
          valueLabel: '67',
          unitLabel: 'cm',
        ),
        _card(
          indicatorLabel: 'P. CEF. / EDAD',
          valueLabel: '44',
          unitLabel: 'cm',
        ),
        _card(
          indicatorLabel: 'IMC / EDAD',
          valueLabel: '17.33',
          unitLabel: 'kg/m²',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: material3Theme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: GrowthResultCard.gap),
                    Expanded(child: GrowthResultCard(result: cards[i])),
                  ],
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('a row of the real faces', () {
    setUpAll(loadRealFonts);

    /// The [level]th level of the card at [index], top to bottom.
    Finder levelOf(WidgetTester tester, int index, int level) => find
        .descendant(
          of: find.byType(GrowthResultCard).at(index),
          matching: find.byType(FittedBox),
        )
        .at(level);

    /// A whole round, in the clinical order, built directly so this group pins
    /// the card and not the mapper.
    final cards = [
      _card(
        valueLabel: '7.5',
        zScoreLabel: '\u22120.04',
        percentileLabel: 'P48',
      ),
      _card(
        indicatorLabel: 'TALLA / EDAD',
        valueLabel: '67',
        unitLabel: 'cm',
        zScoreLabel: '+0.01',
        percentileLabel: 'P51',
      ),
      _card(
        indicatorLabel: 'IMC / EDAD',
        valueLabel: '16.7',
        unitLabel: 'kg/m\u00b2',
        zScoreLabel: '+0.04',
        percentileLabel: 'P52',
      ),
      _card(
        indicatorLabel: 'P. CEF. / EDAD',
        valueLabel: '44',
        unitLabel: 'cm',
        zScoreLabel: '\u22120.02',
        percentileLabel: 'P49',
      ),
    ];

    Future<void> pumpRow(WidgetTester tester, double width) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: material3Theme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: GrowthResultCard.gap),
                    Expanded(
                      child: SizedBox(
                        height: GrowthResultCard.height,
                        child: GrowthResultCard(result: cards[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('prints every value at the size it was set at', (tester) async {
      await pumpRow(tester, 700);

      expect(tester.takeException(), isNull);

      for (var i = 0; i < cards.length; i++) {
        expect(
          scaleOf(tester, levelOf(tester, i, 1)),
          1,
          reason:
              'card $i printed its value smaller than its neighbours, which is '
              'a rounding of the type and not of the measurement',
        );
      }
    });

    testWidgets('never paints a number it had to shrink below 9px', (
      tester,
    ) async {
      await pumpRow(tester, 360);

      expect(tester.takeException(), isNull);

      for (var i = 0; i < cards.length; i++) {
        final value = tester.getSize(
          find.descendant(
            of: levelOf(tester, i, 1),
            matching: find.byType(RichText),
          ),
        );

        expect(
          value.height,
          greaterThanOrEqualTo(9),
          reason: 'card $i printed a number a reader cannot read',
        );
      }
    });
  });

  group('status', () {
    const cases = {
      GrowthStatus.normal: (_normal, 'Normal'),
      GrowthStatus.watch: (_watch, 'Vigilar'),
      GrowthStatus.alert: (_alert, 'Alerta'),
    };

    for (final entry in cases.entries) {
      testWidgets('${entry.key.name} drives the frame and the interpretation '
          'from one palette', (tester) async {
        final (color, label) = entry.value;
        final status = entry.key;

        await _pumpCard(tester, _card(status: status));

        expect(
          (_outline(tester).border! as Border).top.color,
          status.outlineColor,
        );
        expect(
          _lightnessOf(status.outlineColor),
          closeTo(_lightnessOf(color) + 0.1, 0.01),
        );
        expect(_dot(tester).color, status.interpretationColor);
        expect(
          tester.widget<Text>(find.text(label)).style!.color,
          status.interpretationColor,
        );
        expect(find.text(label), findsOneWidget);
      });
    }

    test('keeps the shades of a state tied to its own lightness', () {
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
          _lightnessOf(status.interpretationColor),
          closeTo(_lightnessOf(base) - 0.14, 0.01),
          reason:
              'the interpretation is the state colour as 12px text, which is '
              'the one use of it that has to clear 4.5:1 on white',
        );
      }
    });

    test('gives every state colours of its own, none shared', () {
      final palettes = GrowthStatus.values
          .map(
            (status) => [
              status.color,
              status.outlineColor,
              status.interpretationColor,
            ],
          )
          .toList();

      expect(palettes.toSet().length, palettes.length);
      expect(palettes.expand((palette) => palette).toSet().length, 9);
    });
  });
}
