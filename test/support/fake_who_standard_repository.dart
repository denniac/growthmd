import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/who_lms.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Serves a fixed median per indicator so a calculation can be asserted
/// exactly, without depending on the bundled asset.
///
/// `l = 0` and `s = 1` make WHO's own formula collapse to `z = ln(value / m)`,
/// which is the distribution the indicator medians below are taken from. Every
/// lookup is recorded in [requests] so a test can check which axis value was
/// asked for, which is how a wrong-age bug would show up.
final class FakeWhoStandardRepository implements WhoStandardRepository {
  FakeWhoStandardRepository({
    Map<GrowthIndicator, double>? medians,
    this.failure,
  }) : medians = medians ?? defaultMedians;

  /// Plausible WHO medians at 9 months, the age most of the tests use.
  static const Map<GrowthIndicator, double> defaultMedians = {
    GrowthIndicator.weightForAge: 7.5,
    GrowthIndicator.lengthForAge: 67.0,
    GrowthIndicator.weightForLength: 7.5,
    GrowthIndicator.weightForHeight: 7.5,
    GrowthIndicator.bmiForAge: 16.0,
    GrowthIndicator.headCircumferenceForAge: 43.0,
    GrowthIndicator.armCircumferenceForAge: 14.5,
    GrowthIndicator.tricepsSkinfoldForAge: 8.5,
    GrowthIndicator.subscapularSkinfoldForAge: 6.5,
  };

  final Map<GrowthIndicator, double> medians;

  /// Thrown instead of answering, to exercise the out-of-coverage paths.
  final Object? failure;

  final List<({GrowthIndicator indicator, Sex sex, double position})> requests =
      [];

  @override
  Future<List<WhoLms>> getStandards({
    required GrowthIndicator indicator,
    required Sex sex,
    required double position,
  }) async {
    requests.add((indicator: indicator, sex: sex, position: position));

    final error = failure;

    if (error != null) throw error;

    final median = medians[indicator];

    if (median == null) {
      throw WhoStandardNotAvailableException(
        'No fake median for $indicator, add one to the test.',
      );
    }

    return [WhoLms(l: 0, m: median, s: 1, position: position)];
  }
}
