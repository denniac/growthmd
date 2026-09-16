import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/head_circumference.dart';
import 'package:growthmd/features/measurement/domain/entities/height.dart';
import 'package:growthmd/features/measurement/domain/entities/length.dart';
import 'package:growthmd/features/measurement/domain/entities/weight.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

class WhoStandardLocalEngineRepository implements WhoStandardRepository {
  @override
  GrowthResult armCircumferenceForAge({
    required Sex sex,
    required Age age,
    required HeadCircumference headCircumference,
  }) {
    // TODO: implement armCircumferenceForAge
    throw UnimplementedError();
  }

  @override
  GrowthResult bmiForAge({
    required Sex sex,
    required Age age,
    required Weight weight,
    required Height height,
  }) {
    // TODO: implement bmiForAge
    throw UnimplementedError();
  }

  @override
  GrowthResult headCircumferenceForAge({
    required Sex sex,
    required Age age,
    required HeadCircumference headCircumference,
  }) {
    // TODO: implement headCircumferenceForAge
    throw UnimplementedError();
  }

  @override
  GrowthVelocityResult headCircumferenceVelocity({
    required Sex sex,
    required Age startAge,
    required Age endAge,
    required HeadCircumference startHeadCircumference,
    required HeadCircumference endHeadCircumference,
  }) {
    // TODO: implement headCircumferenceVelocity
    throw UnimplementedError();
  }

  @override
  GrowthResult heightForAge({
    required Sex sex,
    required Age age,
    required Height height,
  }) {
    // TODO: implement heightForAge
    throw UnimplementedError();
  }

  @override
  GrowthResult lengthForAge({
    required Sex sex,
    required Age age,
    required Length length,
  }) {
    // TODO: implement lengthForAge
    throw UnimplementedError();
  }

  @override
  GrowthVelocityResult lengthVelocity({
    required Sex sex,
    required Age startAge,
    required Age endAge,
    required Length startLength,
    required Length endLength,
  }) {
    // TODO: implement lengthVelocity
    throw UnimplementedError();
  }

  @override
  GrowthResult subscapularSkinfoldForAge({
    required Sex sex,
    required Age age,
    required double subscapularSkinfold,
  }) {
    // TODO: implement subscapularSkinfoldForAge
    throw UnimplementedError();
  }

  @override
  GrowthResult tricepsSkinfoldForAge({
    required Sex sex,
    required Age age,
    required double tricepsSkinfold,
  }) {
    // TODO: implement tricepsSkinfoldForAge
    throw UnimplementedError();
  }

  @override
  GrowthResult weightForAge({
    required Sex sex,
    required Age age,
    required Weight weight,
  }) {
    // TODO: implement weightForAge
    throw UnimplementedError();
  }

  @override
  GrowthResult weightForHeight({
    required Sex sex,
    required Weight weight,
    required Height height,
  }) {
    // TODO: implement weightForHeight
    throw UnimplementedError();
  }

  @override
  GrowthResult weightForLength({
    required Sex sex,
    required Weight weight,
    required Length length,
  }) {
    // TODO: implement weightForLength
    throw UnimplementedError();
  }

  @override
  GrowthVelocityResult weightVelocity({
    required Sex sex,
    required Age startAge,
    required Age endAge,
    required Weight startWeight,
    required Weight endWeight,
  }) {
    // TODO: implement weightVelocity
    throw UnimplementedError();
  }
}
