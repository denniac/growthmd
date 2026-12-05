import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:growthmd/domain/exceptions/measurement_exceptions.dart';

import 'package:growthmd/data/models/who_lms_model.dart';
import 'who_standard_data_source.dart';

final class WhoStandardJsonDataSource implements WhoStandardDataSource {
  WhoStandardJsonDataSource({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  static const String _assetPath = 'assets/data/who_standards.min.json';

  final AssetBundle _bundle;

  Future<Map<String, dynamic>>? _standards;

  /// Parsed tables keyed by `<indicator>|<sex>`.
  ///
  /// The asset is immutable for the lifetime of the process, so each table is
  /// parsed once and then reused.
  final Map<String, List<WhoLmsModel>> _tables = {};

  @override
  Future<List<WhoLmsModel>> getLms({
    required String indicator,
    required String sex,
    required double position,
  }) async {
    final table = await _tableFor(indicator, sex);

    final minPosition = table.first.position;
    final maxPosition = table.last.position;

    if (position < minPosition || position > maxPosition) {
      throw WhoStandardOutOfRangeException(
        'No "$indicator" standard for sex "$sex" covers position '
        '$position. Published coverage: $minPosition to $maxPosition.',
      );
    }

    return [_resolveAt(table, position)];
  }

  /// Resolves the LMS parameters at [position] using binary search.
  ///
  /// Returns the exact published row when [position] matches a row within
  /// floating-point tolerance (`1e-12`); otherwise linearly interpolates `l`,
  /// `m` and `s` between the two bracketing rows.
  WhoLmsModel _resolveAt(List<WhoLmsModel> table, double position) {
    var low = 0;
    var high = table.length - 1;

    while (low <= high) {
      final mid = (low + high) >> 1;
      final row = table[mid];

      if ((row.position - position).abs() < 1e-12) {
        return row;
      }

      if (row.position < position) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }

    final lower = table[high];
    final upper = table[low];
    final t = (position - lower.position) / (upper.position - lower.position);

    return WhoLmsModel(
      l: lower.l + (upper.l - lower.l) * t,
      m: lower.m + (upper.m - lower.m) * t,
      s: lower.s + (upper.s - lower.s) * t,
      position: position,
    );
  }

  Future<List<WhoLmsModel>> _tableFor(String indicator, String sex) async {
    final key = '$indicator|$sex';

    final cached = _tables[key];

    if (cached != null) {
      return cached;
    }

    final standards = await _loadStandards();

    final indicatorData = _requireMap(
      standards,
      indicator,
      'Unknown growth indicator "$indicator".',
    );

    final sexData = _requireMap(
      indicatorData,
      sex,
      'Indicator "$indicator" has no standards for sex "$sex".',
    );

    final table = _parseTable(indicator, sex, sexData);

    return _tables[key] = table;
  }

  /// Flattens every published table of an indicator into one axis-sorted list.
  ///
  /// The asset groups rows under range keys such as `0-24` or `36-60`. Those
  /// keys describe which WHO spreadsheet a row came from, not the domain range
  /// of the indicator: `weightForLength` is grouped under `0-24` but spans 45 to
  /// 110 cm, and `armCircumferenceForAge` is grouped under `36-60` but spans 3
  /// to 60 months. Coverage is therefore derived from the axis value carried by
  /// each row, never from the grouping key.
  List<WhoLmsModel> _parseTable(
    String indicator,
    String sex,
    Map<String, dynamic> sexData,
  ) {
    final rows = <WhoLmsModel>[];

    for (final group in sexData.values) {
      if (group is! List) {
        continue;
      }

      for (final raw in group) {
        if (raw is! Map<String, dynamic>) {
          continue;
        }

        try {
          rows.add(WhoLmsModel.fromJson(raw));
        } on FormatException catch (error) {
          throw WhoStandardsFormatException(
            'Invalid row in "$indicator" for sex "$sex": ${error.message}',
          );
        }
      }
    }

    if (rows.isEmpty) {
      throw WhoStandardNotAvailableException(
        'Indicator "$indicator" has no standard rows for sex "$sex".',
      );
    }

    rows.sort((a, b) => a.position.compareTo(b.position));

    return rows;
  }

  Future<Map<String, dynamic>> _loadStandards() {
    return _standards ??= _decodeStandards();
  }

  Future<Map<String, dynamic>> _decodeStandards() async {
    final String json;

    try {
      json = await _bundle.loadString(_assetPath);
    } catch (error) {
      // A missing asset surfaces as a FlutterError, which is not an Exception.
      throw WhoStandardsUnavailableException(
        'Could not load WHO standards asset "$_assetPath": $error',
      );
    }

    final Object? decoded;

    try {
      decoded = jsonDecode(json);
    } on FormatException catch (error) {
      throw WhoStandardsFormatException(
        'WHO standards asset is not valid JSON: ${error.message}',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const WhoStandardsFormatException(
        'WHO standards JSON must contain an object as root.',
      );
    }

    return decoded;
  }

  Map<String, dynamic> _requireMap(
    Map<String, dynamic> source,
    String key,
    String message,
  ) {
    final value = source[key];

    if (value is! Map<String, dynamic>) {
      throw WhoStandardNotAvailableException(message);
    }

    return value;
  }
}
