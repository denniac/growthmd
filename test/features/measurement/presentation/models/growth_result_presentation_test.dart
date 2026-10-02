import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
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

    test('reads BMI with two decimals and every other measure with one', () {
      expect(GrowthIndicator.bmiForAge.decimals, 2);
      expect(GrowthIndicator.weightForAge.decimals, 1);
      expect(GrowthIndicator.headCircumferenceForAge.decimals, 1);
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
          _point(indicator: GrowthIndicator.bmiForAge, value: 17.333),
        ).valueLabel,
        '17.33',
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

      expect(card.valueLabel, '17.33');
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
      expect(_card(_point(percentile: 22.4)).percentileValue, '22');
      expect(_card(_point(percentile: 99.7)).percentileValue, '100');
    });

    test('reads a percentile below one as <1 instead of 0', () {
      expect(
        _card(_point(zScore: -17.36, percentile: 0.0001)).percentileValue,
        '<1',
        reason: 'rounding it to 0 would claim the rarest value of the standard',
      );
    });

    test('is introduced by the caption the layout uses', () {
      expect(_card().percentileCaption, 'Percentil');
    });
  });

  group('status', () {
    test('is the classification the domain already made, not a second one', () {
      expect(_card(_point(zScore: 0.2)).status, GrowthStatus.normal);
      expect(_card(_point(zScore: -1.97)).status, GrowthStatus.watch);
      expect(_card(_point(zScore: -17.36)).status, GrowthStatus.alert);
    });
  });

  group('median', () {
    test(
      'reports the WHO median the value was read against, with its unit',
      () {
        expect(_card(_point(m: 9.1)).medianCaption, 'Mediana OMS');
        expect(_card(_point(m: 9.1)).medianValue, '9.1 kg');
      },
    );

    test('names the unit of the indicator, not the one of the first card', () {
      expect(
        _card(
          _point(indicator: GrowthIndicator.bmiForAge, m: 16.4),
        ).medianValue,
        '16.4 kg/m²',
      );
    });

    test(
      'is read with one decimal, the precision the median is published at',
      () {
        expect(_card(_point(m: 9)).medianValue, '9.0 kg');
      },
    );
  });

  group('reference', () {
    test('carries the position and the unit the score was read at', () {
      final card = _card(_point(referencePosition: 9.5));

      expect(card.referencePosition, 9.5);
      expect(card.referenceUnit, 'meses');
    });

    test('reads a length axis in centimeters, not in months', () {
      final card = _card(
        _point(
          indicator: GrowthIndicator.weightForLength,
          referencePosition: 60,
        ),
      );

      expect(card.referencePosition, 60);
      expect(card.referenceUnit, 'cm');
    });

    test('is told once for the round, not once per card', () {
      final cards = [
        _card(_point(referencePosition: 9)),
        _card(
          _point(indicator: GrowthIndicator.lengthForAge, referencePosition: 9),
        ),
        _card(
          _point(indicator: GrowthIndicator.bmiForAge, referencePosition: 9),
        ),
      ];

      expect(
        GrowthResultPresentation.referenceSummary(cards),
        'Referencia OMS 9 meses',
        reason: 'one age for the whole round is one line for the patient card',
      );
    });

    test('keeps the fraction of a position the WHO tables move by', () {
      expect(
        GrowthResultPresentation.referenceSummary([
          _card(_point(referencePosition: 9.5)),
        ]),
        'Referencia OMS 9.5 meses',
      );
    });

    test('reports every position of a mixed round instead of hiding one', () {
      final cards = [
        _card(_point(referencePosition: 9)),
        _card(
          _point(
            indicator: GrowthIndicator.weightForLength,
            referencePosition: 60,
          ),
        ),
      ];

      expect(
        GrowthResultPresentation.referenceSummary(cards),
        'Referencias OMS 9 meses  ·  60 cm',
      );
    });

    test('has nothing to report for a round with no results', () {
      expect(GrowthResultPresentation.referenceSummary([]), '');
    });
  });

  group('fromResult', () {
    final profile = PatientProfile(sex: Sex.male, age: Age.fromMonths(9));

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

  group('patient summary labels', () {
    test('names the sex the standards were read for', () {
      expect(sexLabel(Sex.female), 'Femenino');
      expect(sexLabel(Sex.male), 'Masculino');
    });

    test('reads a young age in months and an older one in years', () {
      expect(ageLabel(9.6), '9.6 meses');
      expect(ageLabel(24), '2 años');
      expect(ageLabel(27.4), '2 años 3.4 meses');
    });
  });
}
