import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart'
    as chart;
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_chart_data_builder.dart';

/// Which WHO indicator each charted curve is read from.
///
/// The chart speaks in the three measures a professional switches between; the
/// standards speak in indicator names. The mapping lives here so a widget never
/// has to know that "P.Cef." is `headCircumferenceForAge`.
extension GrowthChartIndicatorMapping on chart.GrowthChartIndicator {
  GrowthIndicator? get whoIndicator => switch (this) {
    chart.GrowthChartIndicator.weight => GrowthIndicator.weightForAge,
    chart.GrowthChartIndicator.height => GrowthIndicator.lengthForAge,
    chart.GrowthChartIndicator.headCircumference =>
      GrowthIndicator.headCircumferenceForAge,
  };
}

/// The WHO reference curves behind the growth chart, for the round that is on
/// screen.
///
/// It reads the published standards once per indicator instead of charting the
/// single percentile the round produced: a curve needs every month of the
/// standard, not the one month the child was measured at. Switching indicator
/// reads the other curves, and a round that was not measured for the indicator
/// on display charts the curves without a patient point rather than failing.
class GrowthChartViewModel extends ChangeNotifier {
  GrowthChartViewModel(this._curves);

  final GrowthCurveCalculator _curves;

  chart.GrowthChartIndicator _selected = chart.GrowthChartIndicator.weight;
  chart.GrowthChartData? _data;
  GrowthResult? _result;
  List<GrowthPoint> _trajectory = const [];
  bool _isLoading = false;
  String? _errorMessage;

  /// Counts the loads so a slower read for an indicator the reader has already
  /// left cannot paint over the one they are looking at.
  int _latestLoad = 0;

  /// The indicator on display. It is chart session state rather than widget
  /// state, because it decides which standards get read.
  chart.GrowthChartIndicator get selected => _selected;

  /// The curves to draw, or null while the first read is in flight or after a
  /// failed one. There is deliberately no stale fallback: a curve from another
  /// child or another indicator would be a wrong number on a clinical chart.
  chart.GrowthChartData? get data => _data;

  /// True while the standards are being read.
  bool get isLoading => _isLoading;

  /// Why the curves could not be read, written to be shown as-is.
  String? get errorMessage => _errorMessage;

  /// Reads the curves of [result]'s child.
  ///
  /// [trajectory] is every saved point of the same child, oldest first. The
  /// reference curve is the same whichever round is opened, so it is read again
  /// only when the round, the trajectory or the indicator changed.
  Future<void> show(
    GrowthResult result, {
    List<GrowthPoint> trajectory = const [],
  }) async {
    if (identical(_result, result) &&
        identical(_trajectory, trajectory) &&
        _errorMessage == null) {
      return;
    }

    _result = result;
    _trajectory = trajectory;

    await _load();
  }

  /// Switches the chart to [indicator] and reads its curves.
  Future<void> select(chart.GrowthChartIndicator indicator) async {
    if (indicator == _selected) return;

    _selected = indicator;
    _data = null;
    notifyListeners();

    await _load();
  }

  Future<void> _load() async {
    final result = _result;

    if (result == null) return;

    final whoIndicator = _selected.whoIndicator;

    if (whoIndicator == null) return;

    final load = ++_latestLoad;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final read = await _readCurves(result, whoIndicator);

    // A read for an indicator the reader has already left must not paint over
    // the one they are on, and must not leave the spinner running either.
    if (load != _latestLoad) return;

    _data = read.data;
    _errorMessage = read.errorMessage;
    _isLoading = false;
    notifyListeners();
  }

  /// Reads the curves of [whoIndicator] and turns a typed WHO failure into the
  /// message the chart shows, so the data and the error are always set together:
  /// there is no state where a stale curve and a fresh error disagree.
  Future<({chart.GrowthChartData? data, String? errorMessage})> _readCurves(
    GrowthResult result,
    GrowthIndicator whoIndicator,
  ) async {
    try {
      final curve = await _curves.calculate(
        indicator: whoIndicator,
        sex: result.profile.sex,
        fromMonth: 0,
        toMonth: _lastMonth(result, whoIndicator),
      );

      return (
        data: GrowthChartDataBuilder.fromCurve(
          indicator: _selected,
          rows: curve.rows,
          patient: _patientPoint(result, whoIndicator),
          trajectory: _trajectoryPoints(whoIndicator),
        ),
        errorMessage: null,
      );
    } on WhoStandardsException catch (error, stackTrace) {
      logger.e(
        'WHO curve lookup failed: $error',
        error: error,
        stackTrace: stackTrace,
      );

      return (data: null, errorMessage: error.message);
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to read the WHO curves: $error',
        error: error,
        stackTrace: stackTrace,
      );

      return (
        data: null,
        errorMessage:
            'No se pudieron leer las curvas de crecimiento OMS de este paciente.',
      );
    }
  }

  /// The last month the chart has to cover: the default range, widened when the
  /// child is older than it so their own points stay inside the axes.
  int _lastMonth(GrowthResult result, GrowthIndicator indicator) {
    final defaultMonths = GrowthChartDataBuilder.defaultMaxMonths.ceil();

    var last = math.max(defaultMonths, _currentPointMonth(result, indicator));

    for (final point in _trajectory) {
      if (point.indicator != indicator) continue;

      last = math.max(last, point.referencePosition.ceil());
    }

    return last;
  }

  static int _currentPointMonth(
    GrowthResult result,
    GrowthIndicator indicator,
  ) {
    final point = _pointFor(result, indicator);

    return point == null ? 0 : point.referencePosition.ceil();
  }

  /// Every saved point of [indicator] in the chart's shape, oldest first.
  List<chart.GrowthPoint> _trajectoryPoints(GrowthIndicator indicator) {
    return [
      for (final point in _trajectory)
        if (point.indicator == indicator)
          chart.GrowthPoint(
            ageMonths: point.referencePosition,
            value: point.value,
          ),
    ];
  }

  /// The child's own point for [indicator], or null when the round did not
  /// measure it.
  static chart.GrowthPoint? _patientPoint(
    GrowthResult result,
    GrowthIndicator indicator,
  ) {
    final point = _pointFor(result, indicator);

    if (point == null) return null;

    return chart.GrowthPoint(
      ageMonths: point.referencePosition,
      value: point.value,
    );
  }

  static GrowthPoint? _pointFor(
    GrowthResult result,
    GrowthIndicator indicator,
  ) {
    for (final point in result.points) {
      if (point.indicator == indicator) return point;
    }

    return null;
  }
}
