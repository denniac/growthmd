import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/who_lms.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

abstract interface class WhoStandardResolver {
  WhoLms resolveByAge({
    required GrowthIndicator indicator,
    required Sex sex,
    required Age age,
  });

  WhoLms resolveByLength({
    required GrowthIndicator indicator,
    required Sex sex,
    required double length,
  });

  WhoLms resolveByHeight({
    required GrowthIndicator indicator,
    required Sex sex,
    required double height,
  });
}
