import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';

/// Every WHO indicator computed for one measurement round.
///
/// The profile is kept alongside the points because the sex and the age are
/// what make them interpretable: the same measurement is a different percentile
/// at a different month.
final class GrowthResult {
  const GrowthResult({required this.profile, required this.points});

  /// The demographics the standards were read for.
  final PatientProfile profile;

  /// One entry per indicator that the recorded measurements supported.
  final List<GrowthPoint> points;

  @override
  String toString() =>
      'GrowthResult(${profile.toString()}, ${points.length} points)';
}
