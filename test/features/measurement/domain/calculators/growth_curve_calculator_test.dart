import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/lms_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/percentile_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/who_lms.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// A WHO table served month by month, so a curve can be asserted exactly and
/// the end of the coverage can be exercised without the bundled asset.
final class _TableRepository implements WhoStandardRepository {
  _TableRepository(this.rows);

  /// The published rows, keyed by the month they cover.
  final Map<int, WhoLms> rows;

  final List<({GrowthIndicator indicator, Sex sex, double position})> requests =
      [];

  @override
  Future<List<WhoLms>> getStandards({
    required GrowthIndicator indicator,
    required Sex sex,
    required double position,
  }) async {
    requests.add((indicator: indicator, sex: sex, position: position));

    final row = rows[position.round()];

    if (row == null) {
      throw WhoStandardOutOfRangeException('No standard covers $position.');
    }

    return [row];
  }
}

/// The same table, but answering with nothing at all: a broken implementation,
/// which the calculator has to treat differently from a missing standard.
final class _EmptyRepository implements WhoStandardRepository {
  @override
  Future<List<WhoLms>> getStandards({
    required GrowthIndicator indicator,
    required Sex sex,
    required double position,
  }) async => [];
}

/// A median that grows with the month, keyed by WHO days, so a curve built
/// from it is a curve and not a flat line.
Map<int, WhoLms> _growingTable({int lastMonth = 60}) => {
  for (var month = 0; month <= lastMonth; month++)
    (month * Age.daysPerMonth).round(): WhoLms(
      l: 0.0,
      m: 3 + month * 0.5,
      s: 0.1,
      position: (month * Age.daysPerMonth).round().toDouble(),
    ),
};

void main() {
  const lms = LMSCalculator();
  const percentiles = PercentileCalculator();

  group('bandValues', () {
    test('reads the published median as the median band', () {
      final values = GrowthCurveCalculator.bandValues(
        const WhoLms(l: 0.38, m: 8.9481, s: 0.12268, position: 12),
      );

      expect(values[2], 8.9481);
    });

    test('orders the bands from the outermost to the median', () {
      final values = GrowthCurveCalculator.bandValues(
        const WhoLms(l: -0.2024, m: 8.9481, s: 0.12268, position: 12),
      );

      for (var band = 1; band < values.length; band++) {
        expect(
          values[band],
          greaterThan(values[band - 1]),
          reason:
              'P${GrowthCurveCalculator.bands[band]} must sit above '
              'P${GrowthCurveCalculator.bands[band - 1]}',
        );
      }
    });

    test('lands each band on the percentile it is named after', () {
      // Month 12 female weight-for-age, from the bundled asset.
      const row = WhoLms(l: -0.2024, m: 8.9481, s: 0.12268, position: 12);

      final values = GrowthCurveCalculator.bandValues(row);

      for (var band = 0; band < GrowthCurveCalculator.bands.length; band++) {
        final percentile = GrowthCurveCalculator.bands[band];

        // The median is the published one, not an inverted one.
        final expected = percentile == 50
            ? row.m
            : lms.calculateValue(
                zScore: percentiles.zFromPercentile(percentile),
                l: row.l,
                m: row.m,
                s: row.s,
              );

        expect(values[band], closeTo(expected, 1e-12));
      }
    });

    test('lands every band exactly on the percentile it is named after', () {
      const row = WhoLms(l: 0.35, m: 7.5, s: 0.13, position: 9);

      final values = GrowthCurveCalculator.bandValues(row);

      for (var band = 0; band < GrowthCurveCalculator.bands.length; band++) {
        // Reading the band value back through the scoring method has to return
        // the percentile of the band: that is what ties a charted curve to the
        // percentiles the round reports.
        final z = lms.calculateZScore(
          value: values[band],
          l: row.l,
          m: row.m,
          s: row.s,
        );

        expect(
          percentiles.fromZScore(z),
          closeTo(GrowthCurveCalculator.bands[band], 1e-3),
          reason: 'P${GrowthCurveCalculator.bands[band]}',
        );
      }
    });
  });

  group('calculate', () {
    test('reads one row per month of the requested range', () async {
      final repository = _TableRepository(_growingTable());

      final curve = await GrowthCurveCalculator(repository).calculate(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.female,
        fromMonth: 0,
        toMonth: 24,
      );

      expect(curve.rows, hasLength(25));
      expect(curve.rows.first.month, 0);
      expect(curve.rows.last.month, 24);
      expect(curve.indicator, GrowthIndicator.weightForAge);
      expect(curve.sex, Sex.female);
    });

    test('asks for every month converted to WHO days, in order', () async {
      final repository = _TableRepository(_growingTable());

      await GrowthCurveCalculator(repository).calculate(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.male,
        fromMonth: 0,
        toMonth: 3,
      );

      expect(repository.requests.map((request) => request.position), [
        0,
        (1 * Age.daysPerMonth).round().toDouble(),
        (2 * Age.daysPerMonth).round().toDouble(),
        (3 * Age.daysPerMonth).round().toDouble(),
      ]);
      expect(
        repository.requests.every(
          (request) =>
              request.indicator == GrowthIndicator.weightForAge &&
              request.sex == Sex.male,
        ),
        isTrue,
        reason:
            'the sex and the indicator of the request are the child being '
            'charted, not a default',
      );
    });

    test('reads the bands of each published row', () async {
      final table = _growingTable();
      final repository = _TableRepository(table);

      final curve = await GrowthCurveCalculator(repository).calculate(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.male,
        fromMonth: 0,
        toMonth: 0,
      );

      final row = curve.rows.single;
      final published = table[0]!;
      final values = GrowthCurveCalculator.bandValues(published);

      expect(row.p3, values[0]);
      expect(row.p15, values[1]);
      expect(row.p50, values[2]);
      expect(row.p85, values[3]);
      expect(row.p97, values[4]);
    });

    test('stops at the end of the published coverage', () async {
      // WHO does not publish every indicator from birth; a curve that ends with
      // the coverage is a shorter chart, not a failed read.
      final repository = _TableRepository(_growingTable(lastMonth: 18));

      final curve = await GrowthCurveCalculator(repository).calculate(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.female,
        fromMonth: 0,
        toMonth: 24,
      );

      expect(curve.rows, hasLength(19));
      expect(curve.lastMonth, 18);
    });

    test('reports a typed failure when no month of the range is published', () {
      final repository = _TableRepository(_growingTable(lastMonth: 18));

      expect(
        () => GrowthCurveCalculator(repository).calculate(
          indicator: GrowthIndicator.weightForAge,
          sex: Sex.female,
          fromMonth: 30,
          toMonth: 36,
        ),
        throwsA(isA<WhoStandardNotAvailableException>()),
      );
    });

    test('rejects a range that ends before it starts', () {
      expect(
        () =>
            GrowthCurveCalculator(_TableRepository(_growingTable())).calculate(
              indicator: GrowthIndicator.weightForAge,
              sex: Sex.female,
              fromMonth: 24,
              toMonth: 12,
            ),
        throwsArgumentError,
      );
    });

    test('is deterministic for the same request', () async {
      final calculator = GrowthCurveCalculator(
        _TableRepository(_growingTable()),
      );

      Future<String> read() async {
        final curve = await calculator.calculate(
          indicator: GrowthIndicator.lengthForAge,
          sex: Sex.female,
          fromMonth: 0,
          toMonth: 24,
        );

        return curve.rows
            .map((row) => '${row.month}:${row.p3}/${row.p50}/${row.p97}')
            .join(',');
      }

      expect(await read(), await read());
    });
  });

  group('a broken repository', () {
    test('is not mistaken for a missing standard', () {
      // An empty answer would be indistinguishable from a valid one, so it is
      // read as the broken implementation it is.
      expect(
        () => GrowthCurveCalculator(_EmptyRepository()).calculate(
          indicator: GrowthIndicator.weightForAge,
          sex: Sex.female,
          fromMonth: 0,
          toMonth: 24,
        ),
        throwsA(isA<WhoStandardNotAvailableException>()),
      );
    });
  });
}
