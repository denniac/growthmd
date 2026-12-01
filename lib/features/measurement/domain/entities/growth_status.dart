import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';

/// How a computed metric reads against the WHO / Res. 2465 clinical bands.
enum GrowthStatus {
  normal,
  watch,
  alert;

  /// Distance from the median, in standard deviations, at which a symmetric
  /// metric stops being read as normal.
  static const double watchThreshold = 1;

  /// Distance from the median at which a metric becomes an alert.
  static const double alertThreshold = 2;

  /// Classifies a z-score according to WHO / Res. 2465 per-indicator cutoffs
  /// when [indicator] is provided, or symmetric `±1` / `±2` SD bands when null:
  ///
  /// - `lengthForAge`: `< -2` [alert], `-2 <= z < -1` [watch], `>= -1` [normal]
  ///   (tall children above `+1` or `+2` SD are normal).
  /// - `headCircumferenceForAge`: `|z| >= 2` [alert], `-2 < z < +2` [normal].
  /// - All other indicators (`weightForAge`, `bmiForAge`, `weightForLength`,
  ///   `weightForHeight`, `armCircumferenceForAge`, skinfolds): symmetric
  ///   `|z| < 1` [normal], `1 <= |z| < 2` [watch], `|z| >= 2` [alert].
  static GrowthStatus fromZScore(double zScore, {GrowthIndicator? indicator}) {
    switch (indicator) {
      case GrowthIndicator.lengthForAge:
        if (zScore <= -alertThreshold) return alert;
        if (zScore <= -watchThreshold) return watch;
        return normal;

      case GrowthIndicator.headCircumferenceForAge:
        if (zScore.abs() >= alertThreshold) return alert;
        return normal;

      case null:
      case GrowthIndicator.weightForAge:
      case GrowthIndicator.weightForLength:
      case GrowthIndicator.weightForHeight:
      case GrowthIndicator.bmiForAge:
      case GrowthIndicator.armCircumferenceForAge:
      case GrowthIndicator.tricepsSkinfoldForAge:
      case GrowthIndicator.subscapularSkinfoldForAge:
        final deviation = zScore.abs();
        if (deviation >= alertThreshold) return alert;
        if (deviation >= watchThreshold) return watch;
        return normal;
    }
  }
}
