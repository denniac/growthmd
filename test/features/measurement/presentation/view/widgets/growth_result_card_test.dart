import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';
import 'package:growthmd/features/history/presentation/view/widgets/measurement_status_badge.dart';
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
  IconData icon = Icons.balance,
}) => GrowthResultPresentation(
  indicator: GrowthIndicator.weightForAge,
  indicatorLabel: indicatorLabel,
  valueLabel: valueLabel,
  unitLabel: unitLabel,
  zScoreLabel: zScoreLabel,
  percentileLabel: percentileLabel,
  status: status,
  icon: icon,
);

/// A phone-width surface with the results page's own 16px horizontal padding,
/// so the card is measured in the room it actually has.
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
      theme: material3Theme,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GrowthResultCard(result: card),
        ),
      ),
    ),
  );
}

Finder _withinCard(Finder matching) =>
    find.descendant(of: find.byType(GrowthResultCard), matching: matching);

Size _cardBox(WidgetTester tester) =>
    tester.getSize(find.byType(GrowthResultCard));

/// The 1px frame. Only the card outlines anything, so it is the only decoration
/// carrying a border.
BoxDecoration _outline(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(_withinCard(find.byType(DecoratedBox)))
    .map((box) => box.decoration)
    .whereType<BoxDecoration>()
    .singleWhere((decoration) => decoration.border != null);

/// The single rich-text measurement line: `9 kg  ·  P2     Z −1.97`.
Finder _measurementLine({
  required String value,
  required String unit,
  required String percentile,
  required String zScore,
}) => find.textContaining(
  RegExp(
    '^${RegExp.escape(value)}\\s+${RegExp.escape(unit)}'
    '\\s+·\\s+${RegExp.escape(percentile)}'
    '\\s+Z\\s+${RegExp.escape(zScore)}\$',
  ),
);

/// The child spans of the measurement line.
List<TextSpan> _measurementSpans(WidgetTester tester) {
  final richText = tester
      .widgetList<Text>(_withinCard(find.byType(Text)))
      .singleWhere((text) => text.textSpan != null);
  final root = richText.textSpan! as TextSpan;

  return root.children!.whereType<TextSpan>().toList();
}

/// The WCAG 2.x relative luminance contrast ratio of [color] against
/// [against].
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
    testWidgets(
      'prints the icon, indicator name, measurement line and status badge',
      (tester) async {
        await _pumpCard(tester, _card());

        expect(_withinCard(find.byIcon(Icons.balance)), findsOneWidget);
        expect(find.text('PESO / EDAD'), findsOneWidget);
        expect(
          _measurementLine(
            value: '9',
            unit: 'kg',
            percentile: 'P2',
            zScore: '−1.97',
          ),
          findsOneWidget,
        );
        expect(
          _withinCard(find.byType(MeasurementStatusBadge)),
          findsOneWidget,
        );
        expect(find.text('VIGILAR'), findsOneWidget);
      },
    );

    testWidgets(
      'places the indicator above the measurement line and the badge on the right',
      (tester) async {
        await _pumpCard(tester, _card());

        final indicator = tester.getRect(find.text('PESO / EDAD'));
        final line = tester.getRect(
          _measurementLine(
            value: '9',
            unit: 'kg',
            percentile: 'P2',
            zScore: '−1.97',
          ),
        );
        final badge = tester.getRect(find.byType(MeasurementStatusBadge));

        expect(line.top, greaterThan(indicator.top));
        expect(badge.left, greaterThanOrEqualTo(line.right));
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
          indicatorLabel: 'PERÍMETRO CEFÁLICO / EDAD',
          valueLabel: '24',
          unitLabel: 'cm',
          zScoreLabel: '−17.36',
          percentileLabel: 'P<1',
          icon: Icons.circle_outlined,
        ),
      );

      expect(_withinCard(find.byIcon(Icons.circle_outlined)), findsOneWidget);
      expect(find.text('PERÍMETRO CEFÁLICO / EDAD'), findsOneWidget);
      expect(find.text('ALERTA'), findsOneWidget);
      expect(
        _measurementLine(
          value: '24',
          unit: 'cm',
          percentile: 'P<1',
          zScore: '−17.36',
        ),
        findsOneWidget,
      );
    });
  });

  group('typography', () {
    testWidgets('makes the measured value the largest text on the card', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      final indicatorStyle = tester
          .widget<Text>(find.text('PESO / EDAD'))
          .style!;
      final badgeStyle = tester.widget<Text>(find.text('VIGILAR')).style!;
      final spans = _measurementSpans(tester);
      final valueStyle = spans.first.style!;

      expect(indicatorStyle.fontSize, 11);
      expect(indicatorStyle.fontWeight, FontWeight.w600);
      expect(badgeStyle.fontSize, 11);
      expect(badgeStyle.fontWeight, FontWeight.w600);
      expect(valueStyle.fontSize, 17);
      expect(valueStyle.fontWeight, FontWeight.w600);
    });

    testWidgets('prints every number in mono, never in the copy face', (
      tester,
    ) async {
      await _pumpCard(tester, _card());

      final spans = _measurementSpans(tester);

      expect(
        spans
            .where((span) => span.style!.fontFamily == 'JetBrains Mono')
            .map((span) => span.text),
        ['9', 'P2', '−1.97'],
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

      expect(copy, ['kg', '·', 'Z']);
    });

    testWidgets(
      'clears 4.5:1 contrast for the status badge across all three states',
      (tester) async {
        for (final status in GrowthStatus.values) {
          await _pumpCard(tester, _card(status: status));

          final badgeBackground = Color.alphaBlend(
            status.color.withValues(alpha: 0.08),
            Colors.white,
          );

          expect(
            _contrast(status.interpretationColor, Colors.white),
            greaterThanOrEqualTo(4.5),
            reason: '${status.name} badge text must clear AA on white',
          );
          expect(
            _contrast(status.interpretationColor, badgeBackground),
            greaterThanOrEqualTo(4.5),
            reason: '${status.name} badge text must clear AA on its 8% tint',
          );
        }
      },
    );
  });

  group('geometry', () {
    testWidgets('is the same height whatever it reports, so the list scans', (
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
          icon: Icons.straighten,
        ),
      );
      final skinfold = _cardBox(tester);

      expect(weight.height, GrowthResultCard.height);
      expect(weight.height, 70);
      expect(skinfold.height, weight.height);
    });

    testWidgets('takes the full width the list gives it', (tester) async {
      await _pumpCard(tester, _card());

      expect(_cardBox(tester).width, 328);
    });

    testWidgets('frames the card with 1px on every edge and a 12px radius', (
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
        reason: 'the frame is uniform on all four edges',
      );
      expect(
        _outline(tester).borderRadius,
        BorderRadius.circular(GrowthResultCard.cornerRadius),
      );
      expect(GrowthResultCard.cornerRadius, 12);
    });

    testWidgets('paints no extra side status bar beside the frame and badge', (
      tester,
    ) async {
      await _pumpCard(tester, _card(status: GrowthStatus.alert));

      expect(_withinCard(find.byType(ColoredBox)), findsNothing);

      final decorations = tester
          .widgetList<DecoratedBox>(_withinCard(find.byType(DecoratedBox)))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>();

      expect(
        decorations.where((decoration) => decoration.border != null),
        hasLength(1),
        reason: 'the frame is the only outlined box on the card',
      );
    });

    testWidgets(
      'ellipsises long labels and scales wide lines without overflow',
      (tester) async {
        await _pumpCard(
          tester,
          _card(
            indicatorLabel: 'PLIEGUE SUBESCAPULAR / EDAD',
            valueLabel: '17.3',
            unitLabel: 'kg/m²',
            zScoreLabel: '−17.36',
            percentileLabel: 'P<1',
          ),
          width: 260,
        );

        expect(tester.takeException(), isNull);

        final label = tester.widget<Text>(
          find.text('PLIEGUE SUBESCAPULAR / EDAD'),
        );
        expect(label.maxLines, 1);
        expect(label.overflow, TextOverflow.ellipsis);
      },
    );
  });

  group('with the real faces', () {
    setUpAll(loadRealFonts);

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
        icon: Icons.height,
      ),
      _card(
        indicatorLabel: 'IMC / EDAD',
        valueLabel: '16.7',
        unitLabel: 'kg/m\u00b2',
        zScoreLabel: '+0.04',
        percentileLabel: 'P52',
        icon: Icons.calculate_outlined,
      ),
      _card(
        indicatorLabel: 'PERÍMETRO CEFÁLICO / EDAD',
        valueLabel: '44',
        unitLabel: 'cm',
        zScoreLabel: '\u22120.02',
        percentileLabel: 'P49',
        icon: Icons.circle_outlined,
      ),
    ];

    Future<void> pumpList(WidgetTester tester, double width) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: material3Theme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final card in cards)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: GrowthResultCard.gap,
                      ),
                      child: GrowthResultCard(result: card),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'prints every measurement line at full size on a phone-width surface',
      (tester) async {
        await pumpList(tester, 360);

        expect(tester.takeException(), isNull);

        for (var i = 0; i < cards.length; i++) {
          final fitted = find.descendant(
            of: find.byType(GrowthResultCard).at(i),
            matching: find.byType(FittedBox),
          );

          expect(
            scaleOf(tester, fitted),
            1,
            reason: 'card $i should fit at full size inside a 360px phone',
          );
        }
      },
    );
  });

  group('status', () {
    const cases = {
      GrowthStatus.normal: (_normal, 'NORMAL'),
      GrowthStatus.watch: (_watch, 'VIGILAR'),
      GrowthStatus.alert: (_alert, 'ALERTA'),
    };

    for (final entry in cases.entries) {
      testWidgets(
        '${entry.key.name} drives the frame and the status badge from one palette',
        (tester) async {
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
          expect(
            tester.widget<Text>(find.text(label)).style!.color,
            status.interpretationColor,
          );
          expect(find.text(label), findsOneWidget);
        },
      );
    }

    test('keeps the shades of a state tied to its own lightness', () {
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
              'the badge ink is darkened so small text clears 4.5:1 on white',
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
