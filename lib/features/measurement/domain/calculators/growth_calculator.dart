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
///
/// Only the age-based indicators are computed, because those are the ones the
/// bundled tables cover from 0 to 60 months and the ones a measurement round
/// always has enough data for. The length-based ones (`weightForLength`,
/// `weightForHeight`) need to know whether the child was measured lying down or
/// standing, which is not recorded yet.
class GrowthCalculator {
  const GrowthCalculator(this._standards);

  final WhoStandardRepository _standards;

  static const LMSCalculator _lms = LMSCalculator();
  static const PercentileCalculator _percentiles = PercentileCalculator();
  static const BMICalculator _bmi = BMICalculator();

  /// Computes every age-based indicator the recorded measurements support.
  ///
  /// Head circumference only produces a point when it was measured; the rest is
  /// data a measurement round always requires.
  ///
  /// Throws a `WhoStandardsException` when the child's age falls outside the
  /// published coverage, rather than returning a partial or wrong percentile.
  Future<GrowthResult> calculate({
    required Measurements measurements,
    required PatientProfile profile,
  }) async {
    final position = profile.months;

    final points = <GrowthPoint>[
      await _pointFor(
        indicator: GrowthIndicator.weightForAge,
        value: measurements.weight,
        sex: profile.sex,
        position: position,
      ),

      await _pointFor(
        indicator: GrowthIndicator.lengthForAge,
        value: measurements.height,
        sex: profile.sex,
        position: position,
      ),

      await _pointFor(
        indicator: GrowthIndicator.bmiForAge,
        value: _bmi.calculate(
          weightKg: measurements.weight,
          heightCm: measurements.height,
        ),
        sex: profile.sex,
        position: position,
      ),

      if (measurements.headCircumference case final headCircumference?)
        await _pointFor(
          indicator: GrowthIndicator.headCircumferenceForAge,
          value: headCircumference,
          sex: profile.sex,
          position: position,
        ),
    ];

    return GrowthResult(profile: profile, points: List.unmodifiable(points));
  }

  /// Scores a single measurement against the published row for [position].
  Future<GrowthPoint> _pointFor({
    required GrowthIndicator indicator,
    required double value,
    required Sex sex,
    required double position,
  }) async {
    final rows = await _standards.getStandards(
      indicator: indicator,
      sex: sex,
      position: position,
    );

    // The repository resolves the closest published row and raises a typed
    // failure when none covers the position, so a row is always here. An empty
    // list would mean a broken implementation, not a missing standard.
    final row = rows.first;

    final zScore = _lms.calculateZScore(
      value: value,
      l: row.l,
      m: row.m,
      s: row.s,
    );

    return GrowthPoint(
      indicator: indicator,
      sex: sex,
      value: value,
      referencePosition: row.position,
      l: row.l,
      m: row.m,
      s: row.s,
      zScore: zScore,
      percentile: _percentiles.fromZScore(zScore),
    );
  }
}
