import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// A point the mapper can read, standing in for one the calculator produced.
GrowthPoint _point({
  GrowthIndicator indicator = GrowthIndicator.weightForAge,
  double value = 9,
  double zScore = -1.97,
  double percentile = 2,
  double m = 9.1,
  double referencePosition = 9,
}) => GrowthPoint(
  indicator: indicator,
  sex: Sex.male,
  value: value,
  referencePosition: referencePosition,
  l: 0,
  m: m,
  s: 1,
  zScore: zScore,
  percentile: percentile,
);

GrowthResultPresentation _card([GrowthPoint? point]) =>
    GrowthResultPresentation.fromPoint(point ?? _point());

void main() {
  group('indicator presentation', () {
    test('names the indicators for a reader, never with the enum name', () {
      expect(GrowthIndicator.weightForAge.label, 'PESO / EDAD');
      expect(GrowthIndicator.lengthForAge.label, 'TALLA / EDAD');
      expect(
        GrowthIndicator.headCircumferenceForAge.label,
        'PERÍMETRO CEFÁLICO / EDAD',
      );
      expect(
        GrowthIndicator.armCircumferenceForAge.label,
        'PERÍMETRO BRAZAL / EDAD',
      );
      expect(
        GrowthIndicator.armCircumferenceForAge.label,
        isNot(contains('armCircumferenceForAge')),
      );
    });

    test(
      'takes the unit from the indicator, so the card never hardcodes it',
      () {
        expect(GrowthIndicator.weightForAge.unit, 'kg');
        expect(GrowthIndicator.lengthForAge.unit, 'cm');
        expect(GrowthIndicator.bmiForAge.unit, 'kg/m²');
        expect(GrowthIndicator.tricepsSkinfoldForAge.unit, 'mm');
      },
    );

    test('reads every measure with one decimal', () {
      // BMI was the exception, and the exception cost more than it bought: its
      // five-character value beside the longest unit in the app was the one line
      // of a card that had to be scaled down, so its value was read a size
      // smaller than every other card's.
      for (final indicator in GrowthIndicator.values) {
        expect(indicator.decimals, 1, reason: indicator.name);
      }
    });
  });

  group('measured value', () {
    test('drops the decimals of a whole value', () {
      expect(
        _card(
          _point(indicator: GrowthIndicator.weightForAge, value: 9.0),
        ).valueLabel,
        '9',
      );
      expect(
        _card(
          _point(indicator: GrowthIndicator.lengthForAge, value: 82.0),
        ).valueLabel,
        '82',
      );
    });

    test('keeps the decimals a value actually has', () {
      expect(
        _card(
          _point(indicator: GrowthIndicator.weightForAge, value: 9.5),
        ).valueLabel,
        '9.5',
      );
      expect(
        _card(
          _point(indicator: GrowthIndicator.bmiForAge, value: 17.33),
        ).valueLabel,
        '17.3',
      );
    });

    test('never shows the internal precision of the double behind it', () {
      expect(
        _card(
          _point(indicator: GrowthIndicator.weightForAge, value: 9.0000000001),
        ).valueLabel,
        '9',
      );
    });

    test('carries the unit from the indicator next to the number', () {
      final card = _card(
        _point(indicator: GrowthIndicator.bmiForAge, value: 17.33),
      );

      expect(card.valueLabel, '17.3');
      expect(card.unitLabel, 'kg/m²');
    });
  });

  group('z-score', () {
    test('reads with two decimals and a sign on both sides', () {
      expect(_card(_point(zScore: -1.97)).zScoreLabel, '−1.97');
      expect(_card(_point(zScore: -0.77)).zScoreLabel, '−0.77');
      expect(_card(_point(zScore: -17.36)).zScoreLabel, '−17.36');
      expect(_card(_point(zScore: 1.2)).zScoreLabel, '+1.20');
      expect(_card(_point(zScore: 0)).zScoreLabel, '+0.00');
    });

    test('uses a minus sign, not a hyphen, so the sign is never a dash', () {
      expect(_card(_point(zScore: -1.97)).zScoreLabel, isNot(contains('-')));
    });
  });

  group('percentile', () {
    test('rounds to the whole percentile a reader would say out loud', () {
      expect(_card(_point(percentile: 22.4)).percentileLabel, 'P22');
      expect(_card(_point(percentile: 99.7)).percentileLabel, 'P100');
    });

    test('reads a percentile below one as P<1 instead of P0', () {
      expect(
        _card(_point(zScore: -17.36, percentile: 0.0001)).percentileLabel,
        'P<1',
        reason: 'rounding it to 0 would claim the rarest value of the standard',
      );
    });

    test('is the compact form, so it fits beside the z-score', () {
      expect(
        _card().percentileLabel,
        isNot(contains('Percentil')),
        reason:
            'the card prints four readings in a column narrow enough for one '
            'word before the value, and `Percentil 65` spends it on a caption',
      );
    });
  });

  group('status', () {
    test('is the classification the domain already made, not a second one', () {
      expect(_card(_point(zScore: 0.2)).status, GrowthStatus.normal);
      expect(_card(_point(zScore: -1.97)).status, GrowthStatus.watch);
      expect(_card(_point(zScore: -17.36)).status, GrowthStatus.alert);
    });

    test('is worded as a word, not as the uppercase a filled badge needed', () {
      expect(GrowthStatus.normal.label, 'Normal');
      expect(GrowthStatus.watch.label, 'Vigilar');
      expect(GrowthStatus.alert.label, 'Alerta');
    });
  });

  group('fromResult', () {
    final profile = PatientProfile(
      sex: Sex.male,
      birthDate: DateTime(2024, 1, 15),
      measurementDate: DateTime(2024, 10, 15),
    );

    List<GrowthIndicator> clinicalOrderOf(List<GrowthPoint> points) =>
        GrowthResultPresentation.fromResult(
          GrowthResult(profile: profile, points: points),
        ).map((card) => card.indicator).toList();

    test('reads in the clinical order, not the computed order', () {
      final order = clinicalOrderOf([
        _point(indicator: GrowthIndicator.headCircumferenceForAge),
        _point(indicator: GrowthIndicator.bmiForAge),
        _point(indicator: GrowthIndicator.lengthForAge),
        _point(indicator: GrowthIndicator.weightForAge),
      ]);

      expect(order, [
        GrowthIndicator.weightForAge,
        GrowthIndicator.lengthForAge,
        GrowthIndicator.bmiForAge,
        GrowthIndicator.headCircumferenceForAge,
      ]);
    });

    test('keeps the two weight-for-size indicators next to each other', () {
      final order = clinicalOrderOf([
        _point(indicator: GrowthIndicator.subscapularSkinfoldForAge),
        _point(indicator: GrowthIndicator.weightForHeight),
        _point(indicator: GrowthIndicator.armCircumferenceForAge),
        _point(indicator: GrowthIndicator.weightForLength),
        _point(indicator: GrowthIndicator.tricepsSkinfoldForAge),
      ]);

      expect(order, [
        GrowthIndicator.weightForLength,
        GrowthIndicator.weightForHeight,
        GrowthIndicator.armCircumferenceForAge,
        GrowthIndicator.tricepsSkinfoldForAge,
        GrowthIndicator.subscapularSkinfoldForAge,
      ]);
    });

    test('is unchanged by the order the calculator emitted the points in', () {
      final points = [
        _point(indicator: GrowthIndicator.lengthForAge),
        _point(indicator: GrowthIndicator.weightForAge),
        _point(indicator: GrowthIndicator.bmiForAge),
      ];

      expect(
        clinicalOrderOf(points),
        clinicalOrderOf(points.reversed.toList()),
      );
    });
  });
}
