import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';

/// One row of the static z-score reference the results legend prints.
///
/// The legend is a table, and this is its row: the interval as the reference is
/// written (`< -2`), the word the interval reads as (`Bajo`) and the state it is
/// painted in. The bounds are the [GrowthStatus] thresholds rather than numbers
/// restated here, so tightening a clinical limit moves the legend with the
/// classification instead of leaving the two to disagree.
final class ZScoreReferenceBand {
  const ZScoreReferenceBand({
    required this.rangeLabel,
    required this.label,
    required this.status,
  });

  /// The interval as the reference is read: `< -2`, `-2 a -1`, `-1 a +1`.
  final String rangeLabel;

  /// The word the interval reads as: `Bajo`, `Vigilar`, `Normal`, `Alto`.
  final String label;

  /// The state the interval shares with the result cards, so the legend and a
  /// card cannot disagree about what a band looks like.
  final GrowthStatus status;

  /// The five intervals, low to high, built from the clinical thresholds.
  ///
  /// `Normal` is the band between the two watch thresholds and `Alto` mirrors
  /// `Bajo` around the median, which is why the same [GrowthStatus] appears
  /// twice: the legend names the side of the deviation, the card names how far
  /// from the median it is.
  static final List<ZScoreReferenceBand> all = List.unmodifiable([
    ZScoreReferenceBand(
      rangeLabel: '< -${_bound(GrowthStatus.alertThreshold)}',
      label: 'Bajo',
      status: GrowthStatus.alert,
    ),
    ZScoreReferenceBand(
      rangeLabel:
          '-${_bound(GrowthStatus.alertThreshold)} a '
          '-${_bound(GrowthStatus.watchThreshold)}',
      label: 'Vigilar',
      status: GrowthStatus.watch,
    ),
    ZScoreReferenceBand(
      rangeLabel:
          '-${_bound(GrowthStatus.watchThreshold)} a '
          '+${_bound(GrowthStatus.watchThreshold)}',
      label: 'Normal',
      status: GrowthStatus.normal,
    ),
    ZScoreReferenceBand(
      rangeLabel:
          '+${_bound(GrowthStatus.watchThreshold)} a '
          '+${_bound(GrowthStatus.alertThreshold)}',
      label: 'Vigilar',
      status: GrowthStatus.watch,
    ),
    ZScoreReferenceBand(
      rangeLabel: '> +${_bound(GrowthStatus.alertThreshold)}',
      label: 'Alto',
      status: GrowthStatus.alert,
    ),
  ]);

  /// A threshold as a whole number when it has no fraction: `2`, not `2.0`.
  static String _bound(double threshold) =>
      threshold == threshold.roundToDouble()
      ? threshold.toInt().toString()
      : threshold.toString();
}
