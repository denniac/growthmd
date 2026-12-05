import 'package:growthmd/features/measurement/domain/calculators/bmi_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/lms_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/percentile_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Turns a validated [Measurements] plus the child's [PatientProfile] into WHO
/// z-scores and percentiles.
///
/// It is the seam between the two halves of the WHO pipeline: [LMSCalculator]
/// and [PercentileCalculator] are pure functions over an `l`/`m`/`s` triple,
/// and this supplies the triple by reading the bundled standards through
/// [WhoStandardRepository].
class GrowthCalculator {
  const GrowthCalculator(this._standards);

  final WhoStandardRepository _standards;

  static const LMSCalculator _lms = LMSCalculator();
  static const PercentileCalculator _percentiles = PercentileCalculator();
  static const BMICalculator _bmi = BMICalculator();

  /// First day at which WHO switches from recumbent length (`0..730` days) to
  /// standing height (`731..1856` days).
  static const int recumbentCutoffDays = 731;

  /// WHO adjustment applied when measurement posture differs from the child's
  /// age-standard posture (`+0.7 cm` when standing under 24 months; `-0.7 cm`
  /// when recumbent at 24 months or older).
  static const double postureAdjustmentCm = 0.7;

  /// Computes every applicable WHO indicator the recorded measurements support.
  ///
  /// Throws a `WhoStandardsException` when an indicator falls outside the
  /// published WHO coverage, rather than returning a partial or wrong
  /// percentile.
  Future<GrowthResult> calculate({
    required Measurements measurements,
    required PatientProfile profile,
  }) async {
    final ageDays = profile.age.days;
    final dayPosition = ageDays.toDouble();
    final monthPosition = profile.months;
    final effectiveHeightCm = _adjustedHeightCm(measurements, ageDays);

    final points = <GrowthPoint>[
      await _pointFor(
        indicator: GrowthIndicator.weightForAge,
        value: measurements.weight,
        sex: profile.sex,
        queryPosition: dayPosition,
        referencePosition: monthPosition,
      ),
      await _pointFor(
        indicator: GrowthIndicator.lengthForAge,
        value: effectiveHeightCm,
        sex: profile.sex,
        queryPosition: dayPosition,
        referencePosition: monthPosition,
      ),
      if (measurements.lengthPosition != null)
        await _pointFor(
          indicator: ageDays < recumbentCutoffDays
              ? GrowthIndicator.weightForLength
              : GrowthIndicator.weightForHeight,
          value: measurements.weight,
          sex: profile.sex,
          queryPosition: effectiveHeightCm,
          referencePosition: effectiveHeightCm,
        ),
      await _pointFor(
        indicator: GrowthIndicator.bmiForAge,
        value: _bmi.calculate(
          weightKg: measurements.weight,
          heightCm: effectiveHeightCm,
        ),
        sex: profile.sex,
        queryPosition: dayPosition,
        referencePosition: monthPosition,
      ),
      if (measurements.headCircumference case final headCircumference?)
        await _pointFor(
          indicator: GrowthIndicator.headCircumferenceForAge,
          value: headCircumference,
          sex: profile.sex,
          queryPosition: dayPosition,
          referencePosition: monthPosition,
        ),
      if (measurements.armCircumference case final armCircumference?)
        await _pointFor(
          indicator: GrowthIndicator.armCircumferenceForAge,
          value: armCircumference,
          sex: profile.sex,
          queryPosition: dayPosition,
          referencePosition: monthPosition,
        ),
      if (measurements.tricepsSkinfold case final tricepsSkinfold?)
        await _pointFor(
          indicator: GrowthIndicator.tricepsSkinfoldForAge,
          value: tricepsSkinfold,
          sex: profile.sex,
          queryPosition: dayPosition,
          referencePosition: monthPosition,
        ),
      if (measurements.subscapularSkinfold case final subscapularSkinfold?)
        await _pointFor(
          indicator: GrowthIndicator.subscapularSkinfoldForAge,
          value: subscapularSkinfold,
          sex: profile.sex,
          queryPosition: dayPosition,
          referencePosition: monthPosition,
        ),
    ];

    return GrowthResult(profile: profile, points: List.unmodifiable(points));
  }

  /// Applies the WHO `0.7 cm` conversion when measurement posture differs from
  /// the child's age-standard posture.
  static double _adjustedHeightCm(Measurements measurements, int ageDays) {
    final position = measurements.lengthPosition;

    if (position == null) return measurements.height;

    if (ageDays < recumbentCutoffDays &&
        position == LengthMeasurementPosition.standing) {
      return measurements.height + postureAdjustmentCm;
    }

    if (ageDays >= recumbentCutoffDays &&
        position == LengthMeasurementPosition.recumbent) {
      return measurements.height - postureAdjustmentCm;
    }

    return measurements.height;
  }

  /// Scores a single measurement against the published standard at
  /// [queryPosition], recording [referencePosition] for charting and history.
  Future<GrowthPoint> _pointFor({
    required GrowthIndicator indicator,
    required double value,
    required Sex sex,
    required double queryPosition,
    required double referencePosition,
  }) async {
    final rows = await _standards.getStandards(
      indicator: indicator,
      sex: sex,
      position: queryPosition,
    );

    // The repository resolves the published row and raises a typed failure when
    // none covers the position, so a row is always here. An empty list would
    // mean a broken implementation, not a missing standard.
    final row = rows.first;

    final zScore = _lms.calculateZScore(
      value: value,
      l: row.l,
      m: row.m,
      s: row.s,
      restrictTails: indicator.usesRestrictedLms,
    );

    return GrowthPoint(
      indicator: indicator,
      sex: sex,
      value: value,
      referencePosition: referencePosition,
      l: row.l,
      m: row.m,
      s: row.s,
      zScore: zScore,
      percentile: _percentiles.fromZScore(zScore),
    );
  }
}
