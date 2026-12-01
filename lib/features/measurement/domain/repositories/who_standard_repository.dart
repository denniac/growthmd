import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/who_lms.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Read access to the bundled WHO child growth standards.
///
/// Implementations return the raw LMS triplets published by WHO; converting a
/// measurement into a z-score and percentile is the responsibility of
/// `LMSCalculator` and `PercentileCalculator` in `domain/calculators`.
abstract interface class WhoStandardRepository {
  /// Returns the standard row covering [position] along the indicator axis.
  ///
  /// [position] is age in days (`0..1856`) for age-based indicators, and length
  /// or height in centimeters (`0.1 cm` resolution) for `weightForLength` and
  /// `weightForHeight`. When [position] falls between two published rows, `l`,
  /// `m` and `s` are linearly interpolated.
  ///
  /// Throws a `WhoStandardsException` when the indicator, the sex or the
  /// position has no published standard.
  Future<List<WhoLms>> getStandards({
    required GrowthIndicator indicator,
    required Sex sex,
    required double position,
  });
}
