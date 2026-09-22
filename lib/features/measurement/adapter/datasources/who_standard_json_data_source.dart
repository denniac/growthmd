import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/who_lms_model.dart';
import 'who_standard_data_source.dart';

final class WhoStandardJsonDataSource
    implements WhoStandardDataSource {
  WhoStandardJsonDataSource({
    AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle;

  static const String _assetPath = 'assets/data/who_standards.json';

  final AssetBundle _bundle;

  Map<String, dynamic>? _standards;

  @override
  Future<List<WhoLmsModel>> getLms({
    required String indicator,
    required String sex,
    required double position,
  }) async {
    final standards = await _loadStandards();

    final indicatorData = _getMap(
      standards,
      indicator,
    );

    if (indicatorData == null) {
      return const [];
    }

    final sexData = _getMap(
      indicatorData,
      sex,
    );

    if (sexData == null) {
      return const [];
    }

    final rangeData = _findRange(
      sexData,
      position,
    );

    if (rangeData == null) {
      return const [];
    }

    return rangeData
        .whereType<Map<String, dynamic>>()
        .map(WhoLmsModel.fromJson)
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> _loadStandards() async {
    if (_standards != null) {
      return _standards!;
    }

    final json = await _bundle.loadString(_assetPath);
    final decoded = jsonDecode(json);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'WHO standards JSON must contain an object as root.',
      );
    }

    _standards = decoded;

    return decoded;
  }

  Map<String, dynamic>? _getMap(
    Map<String, dynamic> source,
    String key,
  ) {
    final value = source[key];

    if (value is Map<String, dynamic>) {
      return value;
    }

    return null;
  }

  List<dynamic>? _findRange(
    Map<String, dynamic> ranges,
    double position,
  ) {
    for (final entry in ranges.entries) {
      final range = _parseRange(entry.key);

      if (range == null) {
        continue;
      }

      if (position >= range.min && position <= range.max) {
        final value = entry.value;

        if (value is List) {
          return value;
        }
      }
    }

    return null;
  }

  _WhoRange? _parseRange(String key) {
    final parts = key.split('-');

    if (parts.length != 2) {
      return null;
    }

    final min = double.tryParse(parts[0]);
    final max = double.tryParse(parts[1]);

    if (min == null || max == null || min > max) {
      return null;
    }

    return _WhoRange(
      min: min,
      max: max,
    );
  }
}

final class _WhoRange {
  const _WhoRange({
    required this.min,
    required this.max,
  });

  final double min;
  final double max;
}
