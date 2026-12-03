import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart'
    as chart;
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/domain/entities/who_lms.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/growth_chart_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

import '../../../../support/fake_who_standard_repository.dart';

/// A child measured [monthsBack] months after [_birthDate], which is how the
/// tests pin an age instead of moving with the wall clock.
final _birthDate = DateTime.utc(2024, 1, 1);

PatientProfile _profile({int monthsBack = 9}) => PatientProfile(
  sex: Sex.female,
  birthDate: _birthDate,
  measurementDate: DateTime.utc(
    _birthDate.year + monthsBack ~/ 12,
    _birthDate.month + monthsBack % 12,
    _birthDate.day,
  ),
);

GrowthPoint _point({
  required GrowthIndicator indicator,
  required double value,
  required double position,
}) => GrowthPoint(
  indicator: indicator,
  sex: Sex.female,
  value: value,
  referencePosition: position,
  l: 0,
  m: 7.5,
  s: 1,
  zScore: 0,
  percentile: 50,
);

/// A round carrying only the indicators a test cares about, so a missing one is
/// deliberate rather than an accident of the calculator.
GrowthResult _roundAt(double position) => GrowthResult(
  profile: _profile(),
  points: [
    _point(
      indicator: GrowthIndicator.weightForAge,
      value: 7.5,
      position: position,
    ),
    _point(
      indicator: GrowthIndicator.lengthForAge,
      value: 67,
      position: position,
    ),
  ],
);

/// The same medians the fake repository serves, but slowly enough for a slower
/// read to lose the race against a later one.
final class _SlowRepository implements WhoStandardRepository {
  _SlowRepository([FakeWhoStandardRepository? delegate])
    : _delegate = delegate ?? FakeWhoStandardRepository();

  final FakeWhoStandardRepository _delegate;

  @override
  Future<List<WhoLms>> getStandards({
    required GrowthIndicator indicator,
    required Sex sex,
    required double position,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));

    return _delegate.getStandards(
      indicator: indicator,
      sex: sex,
      position: position,
    );
  }
}

/// The fake medians until it is told otherwise, so a failed read can be observed
/// on a view model that already published a curve.
final class _ToggleRepository implements WhoStandardRepository {
  _ToggleRepository([FakeWhoStandardRepository? delegate])
    : _delegate = delegate ?? FakeWhoStandardRepository();

  final FakeWhoStandardRepository _delegate;

  bool failing = false;

  @override
  Future<List<WhoLms>> getStandards({
    required GrowthIndicator indicator,
    required Sex sex,
    required double position,
  }) {
    if (failing) {
      throw const WhoStandardNotAvailableException('nothing published');
    }

    return _delegate.getStandards(
      indicator: indicator,
      sex: sex,
      position: position,
    );
  }
}

/// An unreadable asset, thrown as something other than a WHO failure so the
/// generic path is the one under test.
final class _UnreadableAsset implements Exception {
  const _UnreadableAsset();
}

void main() {
  group('a round with a weight point', () {
    late GrowthChartViewModel viewModel;

    setUp(() {
      viewModel = GrowthChartViewModel(
        GrowthCurveCalculator(FakeWhoStandardRepository()),
      );
    });

    test('publishes the reference curves of the selected indicator', () async {
      await viewModel.show(_roundAt(9));

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.errorMessage, isNull);

      final data = viewModel.data;

      expect(data, isNotNull);
      expect(data!.indicator, chart.GrowthChartIndicator.weight);
      expect(data.p50, isNotEmpty);
    });

    test('charts every month of the range, so a curve is a curve', () async {
      await viewModel.show(_roundAt(9));

      final data = viewModel.data!;

      // One point per band is not a line: a chart draws nothing for it.
      for (final band in [data.p3, data.p15, data.p50, data.p85, data.p97]) {
        expect(band.length, greaterThan(1));
        expect(band.first.ageMonths, 0);

        var previous = double.negativeInfinity;

        for (final point in band) {
          expect(point.ageMonths, greaterThan(previous));
          previous = point.ageMonths;
        }
      }
    });

    test('plots the child on the curve of their own indicator', () async {
      await viewModel.show(_roundAt(9));

      final data = viewModel.data!;

      expect(data.patient, isNotNull);
      expect(data.patient!.ageMonths, 9);
      expect(data.patient!.value, 7.5);
    });

    test('widens the axis past the default range for an older child', () async {
      await viewModel.show(_roundAt(30));

      final data = viewModel.data!;

      expect(
        data.maxMonths,
        greaterThanOrEqualTo(30),
        reason:
            'a measurement older than the default range must stay inside '
            'the axes',
      );
      expect(data.monthInterval, greaterThanOrEqualTo(1));
    });

    test('reads the standards once per round', () async {
      final repository = FakeWhoStandardRepository();
      final viewModel = GrowthChartViewModel(GrowthCurveCalculator(repository));
      final result = _roundAt(9);

      await viewModel.show(result);
      final afterFirst = repository.requests.length;

      // The results page rebuilds on every state change of the round.
      await viewModel.show(result);
      await viewModel.show(result);

      expect(
        repository.requests.length,
        afterFirst,
        reason: 're-showing the same round must not re-read the WHO tables',
      );
    });

    test('charts the saved trajectory of the indicator on display', () async {
      await viewModel.show(
        _roundAt(9),
        trajectory: [
          _point(
            indicator: GrowthIndicator.weightForAge,
            value: 5,
            position: 3,
          ),
          _point(
            indicator: GrowthIndicator.lengthForAge,
            value: 55,
            position: 3,
          ),
          _point(
            indicator: GrowthIndicator.weightForAge,
            value: 7.5,
            position: 9,
          ),
        ],
      );

      final data = viewModel.data!;

      expect(data.patientTrajectory.map((point) => point.ageMonths), [3, 9]);
      expect(data.patientTrajectory.map((point) => point.value), [5, 7.5]);
    });

    test('re-reads the curves when the trajectory changes', () async {
      final repository = FakeWhoStandardRepository();
      final viewModel = GrowthChartViewModel(GrowthCurveCalculator(repository));
      final result = _roundAt(9);

      await viewModel.show(result);
      final afterFirst = repository.requests.length;

      await viewModel.show(
        result,
        trajectory: [
          _point(
            indicator: GrowthIndicator.weightForAge,
            value: 5,
            position: 3,
          ),
        ],
      );

      expect(repository.requests.length, greaterThan(afterFirst));
    });

    test('re-reads the curves for a new round', () async {
      final repository = FakeWhoStandardRepository();
      final viewModel = GrowthChartViewModel(GrowthCurveCalculator(repository));

      await viewModel.show(_roundAt(9));
      final afterFirst = repository.requests.length;

      await viewModel.show(_roundAt(12));

      expect(repository.requests.length, greaterThan(afterFirst));
    });
  });

  group('switching indicator', () {
    late FakeWhoStandardRepository repository;
    late GrowthChartViewModel viewModel;

    setUp(() {
      repository = FakeWhoStandardRepository();
      viewModel = GrowthChartViewModel(GrowthCurveCalculator(repository));
    });

    test('reads and publishes the other curves', () async {
      await viewModel.show(_roundAt(9));
      final afterFirstLoad = repository.requests.length;

      await viewModel.select(chart.GrowthChartIndicator.height);

      expect(viewModel.selected, chart.GrowthChartIndicator.height);

      final data = viewModel.data!;

      expect(data.indicator, chart.GrowthChartIndicator.height);
      expect(data.p50[9].value, 67);
      expect(
        repository.requests
            .skip(afterFirstLoad)
            .every(
              (request) => request.indicator == GrowthIndicator.lengthForAge,
            ),
        isTrue,
        reason: 'the indicator on display is the one whose standards are read',
      );
    });

    test('keeps the child point of the indicator on display', () async {
      await viewModel.show(_roundAt(9));
      await viewModel.select(chart.GrowthChartIndicator.height);

      final data = viewModel.data!;

      expect(data.patient, isNotNull);
      expect(data.patient!.value, 67);
    });

    test('charts the curves without a point when it was not measured', () async {
      // Head circumference was not measured, so there is no point to plot, but
      // the reference curves are still readable.
      await viewModel.show(_roundAt(9));
      await viewModel.select(chart.GrowthChartIndicator.headCircumference);

      final data = viewModel.data!;

      expect(data.p50, isNotEmpty);
      expect(data.patient, isNull);
    });

    test('ignores a repeated selection of the same indicator', () async {
      await viewModel.show(_roundAt(9));
      final afterFirst = repository.requests.length;

      await viewModel.select(chart.GrowthChartIndicator.weight);

      expect(repository.requests.length, afterFirst);
    });

    test('a slow read for a left indicator never paints', () async {
      final viewModel = GrowthChartViewModel(
        GrowthCurveCalculator(_SlowRepository()),
      );

      final showing = viewModel.show(_roundAt(9));
      final switching = viewModel.select(chart.GrowthChartIndicator.height);

      await Future.wait([showing, switching]);

      expect(
        viewModel.data!.indicator,
        chart.GrowthChartIndicator.height,
        reason: 'the indicator on display is the one that must be charted',
      );
      expect(viewModel.isLoading, isFalse);
    });
  });

  group('a failure to read the standards', () {
    test(
      'reports a typed WHO failure verbatim and publishes no curve',
      () async {
        final viewModel = GrowthChartViewModel(
          GrowthCurveCalculator(
            FakeWhoStandardRepository(
              failure: const WhoStandardNotAvailableException(
                'Indicator "weightForAge" has no standards for sex "female".',
              ),
            ),
          ),
        );

        await viewModel.show(_roundAt(9));

        expect(viewModel.isLoading, isFalse);
        expect(viewModel.data, isNull);
        expect(
          viewModel.errorMessage,
          'Indicator "weightForAge" has no standards for sex "female".',
        );
      },
    );

    test(
      'reports the coverage of an uncovered indicator, not a blank chart',
      () async {
        // Every month is out of coverage, so the curve is empty: that has to be
        // reported as the WHO failure it is rather than drawn as an empty chart.
        final viewModel = GrowthChartViewModel(
          GrowthCurveCalculator(
            FakeWhoStandardRepository(
              failure: const WhoStandardOutOfRangeException(
                'no row covers position 0.',
              ),
            ),
          ),
        );

        await viewModel.show(_roundAt(9));

        expect(viewModel.data, isNull);
        expect(viewModel.errorMessage, contains('publishes no row'));
      },
    );

    test('never leaves the previous curve on display', () async {
      final repository = _ToggleRepository();
      final viewModel = GrowthChartViewModel(GrowthCurveCalculator(repository));

      await viewModel.show(_roundAt(9));
      expect(viewModel.data, isNotNull);

      repository.failing = true;
      await viewModel.select(chart.GrowthChartIndicator.height);

      expect(
        viewModel.data,
        isNull,
        reason: 'a curve from another indicator is a wrong number on a chart',
      );
      expect(viewModel.errorMessage, 'nothing published');
    });

    test('reports an unreadable asset without leaking the error', () async {
      final viewModel = GrowthChartViewModel(
        GrowthCurveCalculator(
          FakeWhoStandardRepository(failure: const _UnreadableAsset()),
        ),
      );

      await viewModel.show(_roundAt(9));

      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.data, isNull);
    });
  });

  group('the WHO indicator behind each charted curve', () {
    test('is the age-based standard of the measure', () {
      expect(
        chart.GrowthChartIndicator.weight.whoIndicator,
        GrowthIndicator.weightForAge,
      );
      expect(
        chart.GrowthChartIndicator.height.whoIndicator,
        GrowthIndicator.lengthForAge,
      );
      expect(
        chart.GrowthChartIndicator.headCircumference.whoIndicator,
        GrowthIndicator.headCircumferenceForAge,
      );
    });
  });

  test('the curve and the scored round agree on the median', () async {
    // The two readers of the standards must not drift: the P50 a curve is drawn
    // at the child's own month is the median the round reports.
    final repository = FakeWhoStandardRepository();
    final viewModel = GrowthChartViewModel(GrowthCurveCalculator(repository));

    await viewModel.show(_roundAt(9));

    final round = await GrowthCalculator(repository).calculate(
      measurements: Measurements(weight: 7.5, height: 67),
      profile: _profile(),
    );

    expect(viewModel.data!.p50[9].value, round.points.first.m);
  });
}
