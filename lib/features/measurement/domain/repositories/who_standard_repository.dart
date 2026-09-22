import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/arm_circumference.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/head_circumference.dart';
import 'package:growthmd/features/measurement/domain/entities/height.dart';
import 'package:growthmd/features/measurement/domain/entities/length.dart';
import 'package:growthmd/features/measurement/domain/entities/subscapular_skinfold.dart';
import 'package:growthmd/features/measurement/domain/entities/triceps_skinfold.dart';
import 'package:growthmd/features/measurement/domain/entities/weight.dart';
import 'package:growthmd/features/measurement/domain/entities/who_lms.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

enum GrowthVelocityType { weight, length, headCircumference }

class GrowthVelocityResult {
  final GrowthVelocityType type;
  final double velocity;
  final double percentile;

  const GrowthVelocityResult({
    required this.type,
    required this.velocity,
    required this.percentile,
  });
}

class GrowthResult {
  final double percentile;
  final double zScore;

  const GrowthResult({required this.percentile, required this.zScore});
}

/*abstract interface class WhoStandardRepository {
  // ─────────────────────────────────────────────
  // 0–60 months
  // ─────────────────────────────────────────────

  /// WHO: Weight-for-age
  GrowthResult weightForAge({
    required Sex sex,
    required Age age,
    required Weight weight,
  });

  /// WHO: Body mass index-for-age
  GrowthResult bmiForAge({
    required Sex sex,
    required Age age,
    required Weight weight,
    required Height height,
  });

  /// WHO: Head circumference-for-age
  GrowthResult headCircumferenceForAge({
    required Sex sex,
    required Age age,
    required HeadCircumference headCircumference,
  });

  /// WHO: Arm circumference-for-age
  ///
  /// Available in the WHO standards from 3 to 60 months.
  GrowthResult armCircumferenceForAge({
    required Sex sex,
    required Age age,
    required ArmCircumference armCircumference,
  });

  /// WHO: Triceps skinfold-for-age
  GrowthResult tricepsSkinfoldForAge({
    required Sex sex,
    required Age age,
    required TricepsSkinfold tricepsSkinfold,
  });

  /// WHO: Subscapular skinfold-for-age
  GrowthResult subscapularSkinfoldForAge({
    required Sex sex,
    required Age age,
    required SubscapularSkinfold subscapularSkinfold,
  });

  // ─────────────────────────────────────────────
  // 0–24 months
  // ─────────────────────────────────────────────

  /// WHO: Length-for-age
  ///
  /// Recumbent length.
  GrowthResult lengthForAge({
    required Sex sex,
    required Age age,
    required Length length,
  });

  /// WHO: Weight-for-length
  GrowthResult weightForLength({
    required Sex sex,
    required Weight weight,
    required Length length,
  });

  /// WHO: Weight velocity
  GrowthVelocityResult weightVelocity({
    required Sex sex,
    required Age startAge,
    required Age endAge,
    required Weight startWeight,
    required Weight endWeight,
  });

  /// WHO: Length velocity
  GrowthVelocityResult lengthVelocity({
    required Sex sex,
    required Age startAge,
    required Age endAge,
    required Length startLength,
    required Length endLength,
  });

  /// WHO: Head circumference velocity
  GrowthVelocityResult headCircumferenceVelocity({
    required Sex sex,
    required Age startAge,
    required Age endAge,
    required HeadCircumference startHeadCircumference,
    required HeadCircumference endHeadCircumference,
  });

  // ─────────────────────────────────────────────
  // 24–60 months
  // ─────────────────────────────────────────────

  /// WHO: Height-for-age
  ///
  /// Standing height.
  GrowthResult heightForAge({
    required Sex sex,
    required Age age,
    required Height height,
  });

  /// WHO: Weight-for-height
  GrowthResult weightForHeight({
    required Sex sex,
    required Weight weight,
    required Height height,
  });
}
*/

abstract interface class WhoStandardRepository {
  Future<List<WhoLms>> getStandards({
    required GrowthIndicator indicator,
    required Sex sex,
    required double position,
  });
}
