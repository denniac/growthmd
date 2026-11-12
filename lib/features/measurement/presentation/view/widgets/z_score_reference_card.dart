import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/presentation/models/z_score_reference_band.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';

/// The static reading key of the WHO z-score bands, printed under the chart.
///
/// It is a legend and not a control: it receives no round and classifies
/// nothing, it only names the banding `GrowthStatus.fromZScore` already applies.
/// Every colour is derived from the `GrowthStatusVisuals` the result cards use,
/// so the key cannot describe a state the cards paint differently.
///
/// ```text
/// REFERENCIA Z-SCORE OMS
/// ┌──────┬────────┬────────┬────────┬──────┐
/// │ < -2 │ -2 a -1│ -1 a +1│ +1 a +2│ > +2 │
/// │ Bajo │ Vigilar│ Normal │ Vigilar│ Alto │
/// └──────┴────────┴────────┴────────┴──────┘
/// ```
class ZScoreReferenceCard extends StatelessWidget {
  const ZScoreReferenceCard({super.key});

  static const double cornerRadius = 12;
  static const double bandCornerRadius = 8;
  static const double bandHeight = 44;

  /// The card's inner margin, shared by the title and the band.
  static const EdgeInsets padding = EdgeInsets.all(12);

  /// The gap the title leaves above the band.
  static const double titleGap = 8;

  /// The white the translucent band fills are composited over, so the tint a
  /// segment shows is a property of the card and not of whatever is behind it.
  static const Color backgroundColor = Colors.white;

  /// The muted grey the title is read in.
  static const Color titleColor = Color(0xFF667085);

  static const double titleFontSize = 10;
  static const double rangeFontSize = 12;
  static const double labelFontSize = 11;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(cornerRadius),
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'REFERENCIA Z-SCORE OMS',
            style: TextStyle(
              fontSize: titleFontSize,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: titleColor,
            ),
          ),

          const SizedBox(height: titleGap),

          const _ReferenceBand(),
        ],
      ),
    );
  }
}

/// The five segments as one band, the outer corners rounded so the end colours
/// respect the card's own radius.
class _ReferenceBand extends StatelessWidget {
  const _ReferenceBand();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(ZScoreReferenceCard.bandCornerRadius),
      child: SizedBox(
        height: ZScoreReferenceCard.bandHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final band in ZScoreReferenceBand.all)
              Expanded(child: _Segment(band: band)),
          ],
        ),
      ),
    );
  }
}

/// One interval and the word it reads as, painted in the state it shares with
/// the result cards.
class _Segment extends StatelessWidget {
  const _Segment({required this.band});

  final ZScoreReferenceBand band;

  /// The fill is the state colour at a low alpha over the white card, so the
  /// legend owns no colour of its own. A `lighten` lift cannot do this for the
  /// three states at once: the red and the amber start much lighter than the
  /// green, and the same lift that pales the green washes them to white and
  /// loses the band's identity.
  static const double _fillOpacity = 0.08;

  @override
  Widget build(BuildContext context) {
    final ink = band.status.interpretationColor;

    return Container(
      key: ValueKey('zscore-${band.rangeLabel}'),
      decoration: BoxDecoration(
        color: band.status.color.withValues(alpha: _fillOpacity),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Line(
            text: band.rangeLabel,
            fontSize: ZScoreReferenceCard.rangeFontSize,
            fontWeight: FontWeight.w600,
            color: ink,
          ),

          const SizedBox(height: 2),

          _Line(
            text: band.label,
            fontSize: ZScoreReferenceCard.labelFontSize,
            fontWeight: FontWeight.w500,
            color: ink,
          ),
        ],
      ),
    );
  }
}

/// One line of a segment, scaled down rather than clipped: the range is the
/// answer the segment gives, and a cut `< -2` is a wrong one.
class _Line extends StatelessWidget {
  const _Line({
    required this.text,
    required this.fontSize,
    required this.fontWeight,
    required this.color,
  });

  final String text;
  final double fontSize;
  final FontWeight fontWeight;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
        ),
      ),
    );
  }
}
