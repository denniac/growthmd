import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// One WHO indicator scored for a single measurement round.
///
/// It carries the whole provenance of the number - the indicator, the sex, the
/// exact published position that was used and the `l`/`m`/`s` triple it came
/// from - so a professional reading the result can tell which reference the
/// percentile was computed against.
final class GrowthPoint {
  const GrowthPoint({
    required this.indicator,
    required this.sex,
    required this.value,
    required this.referencePosition,
    required this.l,
    required this.m,
    required this.s,
    required this.zScore,
    required this.percentile,
  });

  /// The WHO indicator this point belongs to.
  final GrowthIndicator indicator;

  /// The sex the standard was read for.
  final Sex sex;

  /// The measured value, in the unit the indicator is expressed in.
  final double value;

  /// The position on the indicator axis the standard row covers: an age in
  /// months for age-based indicators, a length or height in centimeters for
  /// the weight-for-length and weight-for-height ones.
  final double referencePosition;

  /// Lambda of the published LMS triple.
  final double l;

  /// Mu, the median of the published LMS triple.
  final double m;

  /// Sigma of the published LMS triple.
  final double s;

  /// Standard deviations away from the median.
  final double zScore;

  /// Percentile equivalent of [zScore], in the 0-100 range.
  final double percentile;

  /// Clinical status of this point against the WHO / Res. 2465 cutoffs for
  /// [indicator], derived from [zScore] so it never disagrees with the printed
  /// number.
  GrowthStatus get status =>
      GrowthStatus.fromZScore(zScore, indicator: indicator);

  @override
  String toString() =>
      '$indicator/${sex.name}: value=$value position=$referencePosition '
      'z=$zScore p=$percentile';
}
