import 'package:flutter/material.dart';
import 'package:growthmd/core/ui/theme/color_shades.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';

/// One WHO indicator as a card: what was measured, the median it was read
/// against, how far from that median it sits, and the percentile.
///
/// Every indicator is reported with this single component, so a reader learns
/// one layout and reads all of them. The card is a printer: every word, number
/// and colour comes from [result], and no WHO arithmetic, no percentile and no
/// status classification happens in this file. Tightening a clinical limit is
/// a change to `GrowthStatus` and the mapper, never to the card.
class GrowthResultCard extends StatelessWidget {
  const GrowthResultCard({super.key, required this.result});

  /// Every card is this tall whatever it reports. Cards of different heights
  /// turn a column of results into a ragged list that is harder to scan, and
  /// the scan is the whole point: the flagged card has to be findable without
  /// reading the numbers. Every indicator prints the same three rows, so the
  /// height is a constant rather than a cap.
  static const double height = 100;

  static const double cornerRadius = 17;
  static const double borderWidth = 1;

  /// The status bar on the left edge. It is painted over the card rather than
  /// laid out beside it, so it never eats into the room the value needs.
  static const double statusBarWidth = 4;

  /// The gap the list leaves under a card.
  static const double spacingBelow = 13;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(23, 15, 17, 10);

  final GrowthResultPresentation result;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(cornerRadius),
      ),

      // A foreground decoration so the outline is painted over the status bar
      // instead of under it, where the bar would cover the left edge of the
      // border.
      foregroundDecoration: BoxDecoration(
        border: Border.all(
          color: result.status.outlineColor,
          width: borderWidth,
        ),
        borderRadius: BorderRadius.circular(cornerRadius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cornerRadius - borderWidth),
        child: Stack(
          children: [
            Padding(
              padding: _padding,
              child: _CardBody(result: result),
            ),

            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: statusBarWidth,
              child: ColoredBox(color: result.status.color),
            ),
          ],
        ),
      ),
    );
  }
}

/// The header above the values: the indicator name on the left, its state on
/// the right.
class _CardBody extends StatelessWidget {
  const _CardBody({required this.result});

  final GrowthResultPresentation result;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      // Top aligned, not `spaceBetween` or `end`: the header keeps the card's
      // top padding on every card, whatever the value below it needed, and the
      // slack the fixed height leaves falls under the value instead of between
      // the rows.
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                result.indicatorLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9,

                  // 600, not the 500 the mockup called for: at 9px the jump
                  // from 400 to 500 measures 0.6px of glyph width, so the name
                  // read as light. The label is the one word that says which
                  // measure the card reports, so it has to hold its own at a
                  // glance.
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: Color(0xFF7A8BA3),
                ),
              ),
            ),

            const SizedBox(width: 8),

            _StatusBadge(
              label: result.status.label,
              color: result.status.badgeColor,
            ),
          ],
        ),

        const SizedBox(height: 0),

        _ValueRow(result: result),
      ],
    );
  }
}

/// The measured value with its unit on the left, the deviation from the median
/// and the percentile on the right.
///
/// The value and the z-score share a baseline instead of being centred against
/// each other: they are the two numbers a reader compares, and at 27px against
/// 22px centring leaves the value visibly lower than the z-score next to it.
class _ValueRow extends StatelessWidget {
  const _ValueRow({required this.result});

  /// The gap between the value block and the z-score block.
  static const double _columnsGap = 12;

  final GrowthResultPresentation result;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: _value(),
                ),
              ),
            ),

            const SizedBox(width: _columnsGap),

            _zScore(),
          ],
        ),

        const SizedBox(height: 0),

        Row(
          children: [
            Expanded(child: _median()),

            const SizedBox(width: _columnsGap),

            _percentile(),
          ],
        ),
      ],
    );
  }

  /// The value and its unit as one text, so the number and the unit share a
  /// baseline and the pair is announced as the single value it is.
  ///
  /// A long value - a BMI reading with its unit is the widest one - scales down
  /// into the room the z-score leaves it. It never wraps, because a second line
  /// would break the fixed card height, and it is never truncated, because a
  /// clipped number is a wrong number.
  Widget _value() => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: result.valueLabel,
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w700,
            fontFamily: 'JetBrains Mono',
            color: Color(0xFF101820),
          ),
        ),

        const TextSpan(text: ' '),

        TextSpan(
          text: result.unitLabel,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: Color(0xFF526477),
          ),
        ),
      ],
    ),
    maxLines: 1,
    softWrap: false,
  );

  /// The deviation from the median, in the status colour, as one text so the
  /// prefix and the number are read together.
  Widget _zScore() => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: 'Z',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: result.status.zScoreColor,
          ),
        ),
        TextSpan(
          text: '\u2009\u2009\u2009${result.zScoreLabel}',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            fontFamily: 'JetBrains Mono',
            color: result.status.zScoreColor,
          ),
        ),
      ],
    ),
  );

  /// The WHO median the value was read against, under the value: the same
  /// position on the card as the percentile is under the z-score, so the two
  /// provenance lines read as a pair.
  Widget _median() =>
      _Caption(caption: result.medianCaption, value: result.medianValue);

  Widget _percentile() => _Caption(
    caption: result.percentileCaption,
    value: result.percentileValue,
  );
}

/// A caption and the number it introduces, in the small grey of the metadata
/// rather than in the weight of the values above it.
class _Caption extends StatelessWidget {
  const _Caption({required this.caption, required this.value});

  final String caption;
  final String value;

  /// The muted grey, `#64748B`, not the lighter `#9AA7B7`.
  ///
  /// Measured on the rendered card, not chosen by eye: a 9px glyph has little
  /// ink to antialias, so its edge softness grows as it lightens. `#9AA7B7` gave
  /// a mean edge gradient of 45/255 against 73/255 for the 27px value above it,
  /// and only 2.45:1 of contrast on the white card, under the 4.5:1 that WCAG AA
  /// asks of text this size. `#64748B` reaches 4.76:1 and is the muted token the
  /// rest of the app's metadata already uses, so the provenance lines read as
  /// metadata without turning into the values they sit under.
  static const Color _color = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$caption ',
            style: const TextStyle(
              fontSize: 9,
              color: _color,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.6,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontSize: 9,
              fontFamily: 'JetBrains Mono',
              color: _color,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
      maxLines: 1,
      softWrap: false,

      // Unlike a value, a caption can be cut without making a number wrong, so
      // the longest one elides rather than bleeding into the column next to it.
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// The state of the metric, so a glance separates "in range" from "watch this"
/// without reading the numbers.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 19,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,

          // Tracked out because at 9px and w700 the uppercase letters close on
          // each other and read as a run: 'NORMAL' was legible but cramped.
          letterSpacing: 0.8,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// The one place a state becomes a colour, so the four elements of a card
/// cannot disagree about what `ALERTA` looks like.
///
/// The three shades are derived from [color] rather than written as literals, so
/// changing a state colour moves the whole palette with it. They are resolved
/// once per state through [_paletteFor] rather than in `build`, because
/// [lighten] and [darken] are a lightness round trip through HSL: cheap
/// individually, and pointless to repeat on every rebuild of every card.
extension GrowthStatusVisuals on GrowthStatus {
  /// The state itself: the status bar.
  Color get color => switch (this) {
    GrowthStatus.normal => const Color(0xFF08A850),
    GrowthStatus.watch => const Color(0xFFE28A00),
    GrowthStatus.alert => const Color(0xFFED1C24),
  };

  /// The 1px outline, lifted a tenth of the lightness so the frame reads as a
  /// frame and not as a second status bar.
  Color get outlineColor => _paletteFor(this).outline;

  /// The badge fill, a twentieth darker: white uppercase text at 9px sits on a
  /// saturated fill, and the fill alone reads a shade hotter than the state it
  /// reports.
  Color get badgeColor => _paletteFor(this).badge;

  /// The z-score, a tenth darker than [color]: it is the one number that can
  /// carry the state, so it takes the deepest read of the four.
  Color get zScoreColor => _paletteFor(this).zScore;
}

/// The four colours a state reports as, with its shades already resolved.
class _StatusPalette {
  _StatusPalette(this.color)
    : outline = lighten(color, _outlineLift),
      badge = darken(color, _badgeDip),
      zScore = darken(color, _zScoreDip);

  /// How far each element moves off the state colour.
  static const double _outlineLift = 0.1;
  static const double _badgeDip = 0.02;
  static const double _zScoreDip = 0.1;

  final Color color;
  final Color outline;
  final Color badge;
  final Color zScore;
}

final Map<GrowthStatus, _StatusPalette> _palettes = {
  for (final status in GrowthStatus.values)
    status: _StatusPalette(status.color),
};

_StatusPalette _paletteFor(GrowthStatus status) => _palettes[status]!;
