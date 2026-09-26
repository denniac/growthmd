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
  /// [position] is an age in months for age-based indicators, and a length or
  /// height in centimeters for the weight-for-length and weight-for-height
  /// indicators. When [position] falls between two published rows, the
  /// closest one is returned.
  ///
  /// Throws a `WhoStandardsException` when the indicator, the sex or the
  /// position has no published standard.
  Future<List<WhoLms>> getStandards({
    required GrowthIndicator indicator,
    required Sex sex,
    required double position,
  });
}
