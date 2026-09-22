import 'package:growthmd/features/measurement/domain/entities/who_lms.dart';

enum WhoStandardAxis {
  age,
  length,
  height,
}

final class WhoStandard {
  final double position;
  final WhoStandardAxis axis;
  final WhoLms lms;

  const WhoStandard({
    required this.position,
    required this.axis,
    required this.lms,
  });
}
