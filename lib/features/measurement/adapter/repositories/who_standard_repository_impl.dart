import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

import '../../domain/entities/who_lms.dart';
import '../../domain/repositories/who_standard_repository.dart';
import '../datasources/who_standard_data_source.dart';
import '../models/who_lms_model.dart';

final class WhoStandardRepositoryImpl implements WhoStandardRepository {
  const WhoStandardRepositoryImpl(this._dataSource);

  final WhoStandardDataSource _dataSource;

  @override
  Future<List<WhoLms>> getStandards({
    required GrowthIndicator indicator,
    required Sex sex,
    required double position,
  }) async {
    final models = await _dataSource.getLms(
      indicator: _indicatorKey(indicator),
      sex: _sexKey(sex),
      position: position,
    );

    return models.map(_toDomain).toList(growable: false);
  }

  WhoLms _toDomain(WhoLmsModel model) =>
      WhoLms(l: model.l, m: model.m, s: model.s, position: model.position);

  String _indicatorKey(GrowthIndicator indicator) {
    return switch (indicator) {
      GrowthIndicator.weightForAge => 'weightForAge',
      GrowthIndicator.lengthForAge => 'lengthForAge',
      GrowthIndicator.weightForLength => 'weightForLength',
      GrowthIndicator.bmiForAge => 'bmiForAge',
      GrowthIndicator.headCircumferenceForAge => 'headCircumferenceForAge',
      GrowthIndicator.armCircumferenceForAge => 'armCircumferenceForAge',
      GrowthIndicator.tricepsSkinfoldForAge => 'tricepsSkinfoldForAge',
      GrowthIndicator.subscapularSkinfoldForAge => 'subscapularSkinfoldForAge',
      GrowthIndicator.weightForHeight => 'weightForHeight',
    };
  }

  String _sexKey(Sex sex) {
    return switch (sex) {
      Sex.female => 'female',
      Sex.male => 'male',
    };
  }
}
