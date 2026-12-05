import 'package:growthmd/domain/models/growth_indicator.dart';
import 'package:growthmd/domain/models/patient.dart';

import 'package:growthmd/domain/models/who_lms.dart';
import 'package:growthmd/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/data/services/who_standard_data_source.dart';
import 'package:growthmd/data/models/who_lms_model.dart';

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

  /// Maps a [GrowthIndicator] to its key in the WHO standards asset.
  ///
  /// The asset is keyed by the WHO indicator name, which matches the Dart enum
  /// name for every indicator except one: WHO publishes a single combined
  /// "length/height-for-age" standard covering 0-60 months, because recumbent
  /// length applies up to 24 months and standing height from 24 months on.
  static const Map<GrowthIndicator, String> _indicatorKeys = {
    GrowthIndicator.lengthForAge: 'lengthHeightForAge',
  };

  String _indicatorKey(GrowthIndicator indicator) =>
      _indicatorKeys[indicator] ?? indicator.name;

  String _sexKey(Sex sex) {
    return switch (sex) {
      Sex.female => 'female',
      Sex.male => 'male',
    };
  }
}
