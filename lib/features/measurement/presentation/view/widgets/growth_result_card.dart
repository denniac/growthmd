import 'package:flutter/material.dart';
import 'package:growthmd/core/ui/theme/color_shades.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';

/// One WHO indicator as a card: which measure it is, what was measured, where
/// that reading sits in the reference and how far from the middle it is.
///
/// ```text
/// ┌──────────────────┐
/// │ PESO / EDAD      │
/// │ 9.5 kg           │
/// │ P65   Z +0.39    │
/// │ ● Normal         │
/// └──────────────────┘
/// ```
///
/// The frame is one uniform 1px outline in the state colour, all the way round:
/// a second mark down one edge would give the same state two voices, and a
/// reader looking for the flagged card of a row would have to learn which edge
/// to look at.
///
/// Every indicator is reported with this single component, so a reader learns
/// one layout and reads all of them. The card is a printer: every word, number
/// and colour comes from [result], and no WHO arithmetic, no percentile and no
/// status classification happens in this file. Tightening a clinical limit is
/// a change to `GrowthStatus` and the mapper, never to the card.
///
/// The four levels are the whole card. The row of cards in the results page
/// gives each one an `Expanded` of the available width, so a level that does not
/// fit is scaled down rather than dropped: a clipped number is a wrong number.
class GrowthResultCard extends StatelessWidget {
  const GrowthResultCard({super.key, required this.result});

  /// Every card is this tall whatever it reports. Cards of different heights
  /// turn a row of results into a ragged line that is harder to scan, and the
  /// scan is the whole point: the flagged card has to be findable without
  /// reading the numbers. Every indicator prints the same four levels, so the
  /// height is a constant rather than a cap, and it is what lets the page lay
  /// the row out with `CrossAxisAlignment.stretch`.
  ///
  /// It is the sum of the four levels at their type sizes (17 + 34 + 19 + 17,
  /// the line heights DM Sans and JetBrains Mono actually report for 12, 24,
  /// 13 and 12px), the three `8` gaps between them, the `16` of padding above
  /// and below and the `1` of frame above and below. Nothing is spare, so a
  /// level that has to shrink shrinks rather than pushing the card taller than
  /// the row next to it.
  static const double height = 114;

  static const double cornerRadius = 12;
  static const double borderWidth = 1;

  /// The gap the row leaves between two cards.
  static const double gap = 12;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 16,
  );

  /// The gap between two consecutive levels, so a card of four rows reads as
  /// four blocks and not as a paragraph.
  static const double _levelGap = 0;

  final GrowthResultPresentation result;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: result.status.outlineColor,
          width: borderWidth,
        ),
        borderRadius: BorderRadius.circular(cornerRadius),
      ),
      child: Padding(
        padding: _padding,
        child: _CardBody(result: result),
      ),
    );
  }
}

/// The four levels of the card, top to bottom: the name of the measure, the
/// measured value, the percentile beside the z-score, and the state.
///
/// The column is top aligned rather than `spaceBetween`: whatever the levels
/// did not use falls under the interpretation, so the name of the measure and
/// the value sit at the same height on every card of the row.
class _CardBody extends StatelessWidget {
  const _CardBody({required this.result});

  /// The muted grey, `#64748B`, not the lighter `#7A8BA3` the indicator label
  /// was once printed in.
  ///
  /// The label grew from 9px to 12px and the 4.5:1 AA asks of text that size is
  /// the same at 12px as at 9px, so the label keeps the muted token the rest of
  /// the metadata uses and the one colour the suite can measure.
  static const Color _labelColor = Color(0xFF64748B);

  /// The ink of the numbers, `#526477`: dark enough to read the percentile and
  /// the z-score as data, lighter than the value above them so the value stays
  /// the headline of the card.
  static const Color _dataColor = Color(0xFF526477);

  /// The mark that opens the interpretation, sized to sit beside the word rather
  /// than to shout over it.
  static const double _dotSize = 7;

  /// The gap between the mark and the word it introduces.
  static const double _dotGap = 6;

  /// The sans the two prefixes of the statistics line are written in.
  static const TextStyle _prefixStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: _dataColor,
  );

  /// A number, always mono: the rule this system's typography is built on.
  static const TextStyle _numberStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    fontFamily: 'JetBrains Mono',
    color: _dataColor,
  );

  final GrowthResultPresentation result;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      // Top aligned, not `spaceBetween` or `end`: the levels keep the card's
      // top padding on every card, whatever the value below them had to make
      // room for, so the names of a row line up.
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        _Level(
          child: Text(
            result.indicatorLabel,
            maxLines: 1,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _labelColor,
              letterSpacing: 1.2,
            ),
          ),
        ),

        const SizedBox(height: GrowthResultCard._levelGap),

        _Level(child: _value()),

        const SizedBox(height: GrowthResultCard._levelGap),

        _Level(child: _statistics()),

        const SizedBox(height: GrowthResultCard._levelGap),

        _Level(child: _interpretation()),
      ],
    );
  }

  /// The measured value with its unit, as one text so the pair shares a
  /// baseline and is announced as the single value it is. The unit is never on a
  /// line of its own.
  ///
  /// The value is the largest thing on the card and the only piece of near-black
  /// ink on it: it is what the reader came for.
  Widget _value() => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: result.valueLabel,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'JetBrains Mono',
            color: Color.fromARGB(255, 0, 53, 105),
          ),
        ),

        // The separator belongs to the unit rather than being a run of its own:
        // a span with no style would be measured against the ambient text style
        // instead of the face it sits in.
        TextSpan(
          text: ' ${result.unitLabel}',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            fontFamily: 'JetBrains Mono',
            color: Color(0xFF526477),
          ),
        ),
      ],
    ),
    maxLines: 1,
    softWrap: false,
  );

  /// The percentile and the deviation from the median on one line: `P65   Z
  /// +0.39`.
  ///
  /// They share the line because they are two readings of the same measurement
  /// - one as a rank, one as a distance - and a reader compares them before
  /// either of them against the value above. The `P` and the `Z` are prefixes in
  /// DM Sans and both numbers are mono, so the digits of the two readings line
  /// up against each other.
  ///
  /// The gaps are thin spaces (U+2009) for the reason `DESIGN.md` records for
  /// the prefix gap: a space of JetBrains Mono is `0.6em` and would open a hole
  /// in the line, and `letterSpacing` on a prefix that is a single glyph moves
  /// the number by as much as the prefix, so it never opens the gap at all.
  Widget _statistics() => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: result.percentileLabel, style: _numberStyle),

        const TextSpan(text: '\u2009\u2009\u2009', style: _prefixStyle),

        TextSpan(text: 'Z', style: _prefixStyle),

        const TextSpan(text: '\u2009', style: _prefixStyle),

        TextSpan(text: result.zScoreLabel, style: _numberStyle),
      ],
    ),
    maxLines: 1,
    softWrap: false,
  );

  /// The state of the metric as a word beside a dot of the same colour, so a
  /// glance separates "in range" from "watch this" without reading the numbers.
  ///
  /// The dot is painted rather than typed: it is a mark, not a character, so its
  /// size is a decision instead of a glyph the font may not carry.
  Widget _interpretation() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: _dotSize,
        height: _dotSize,
        decoration: BoxDecoration(
          color: result.status.interpretationColor,
          shape: BoxShape.circle,
        ),
      ),

      const SizedBox(width: _dotGap),

      Text(
        result.status.label,
        maxLines: 1,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: result.status.interpretationColor,
        ),
      ),
    ],
  );
}

/// One level of the card, shrunk rather than cut when the row leaves it less
/// room than the text wants.
///
/// The scale is uniform and left aligned, so a level that has to shrink does so
/// from its left edge like the rest of it: a number is never clipped, a unit is
/// never orphaned on the next line and an indicator name is never abbreviated.
class _Level extends StatelessWidget {
  const _Level({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: child,
    );
  }
}

/// The one place a state becomes a colour, so the elements of a card cannot
/// disagree about what `Alerta` looks like.
///
/// The frame and the interpretation are the only two painted elements left, and
/// both shades are derived from [color] rather than written as literals, so
/// changing a state colour moves the whole palette with it. They are resolved
/// once per state through [_paletteFor] rather than in `build`, because
/// [lighten] and [darken] are a lightness round trip through HSL: cheap
/// individually, and pointless to repeat on every rebuild of every card.
extension GrowthStatusVisuals on GrowthStatus {
  /// The state itself, and the only literal of the three: the outline and the
  /// interpretation are shades of it rather than colours picked beside it, so
  /// the palette cannot drift away from the state it describes.
  Color get color => switch (this) {
    GrowthStatus.normal => const Color(0xFF08A850),
    GrowthStatus.watch => const Color(0xFFE28A00),
    GrowthStatus.alert => const Color(0xFFED1C24),
  };

  /// The 1px frame, lifted a tenth of the lightness so it reads as a frame
  /// around the card and not as the state shouting over its contents.
  Color get outlineColor => _paletteFor(this).outline;

  /// The interpretation, a dot and a word in the state colour.
  ///
  /// Darkened a fourteenth of the lightness, because the state colour is a
  /// saturated fill made to sit under white text, and the same colour as 12px
  /// text on white does not clear the 4.5:1 AA asks of: `#08A850` reaches only
  /// 3.12:1 on the card, `#E28A00` 2.67:1. At `-0.14` the three states read
  /// 6.7:1, 5.2:1 and 7.3:1, and `growth_result_card_test.dart` measures them.
  Color get interpretationColor => _paletteFor(this).interpretation;
}

/// The colours a state reports as, with its shades already resolved.
class _StatusPalette {
  _StatusPalette(this.color)
    : outline = lighten(color, _outlineLift),
      interpretation = darken(color, _interpretationDip);

  /// How far each element moves off the state colour.
  static const double _outlineLift = 0.1;
  static const double _interpretationDip = 0.14;

  final Color color;
  final Color outline;
  final Color interpretation;
}

final Map<GrowthStatus, _StatusPalette> _palettes = {
  for (final status in GrowthStatus.values)
    status: _StatusPalette(status.color),
};

_StatusPalette _paletteFor(GrowthStatus status) => _palettes[status]!;
