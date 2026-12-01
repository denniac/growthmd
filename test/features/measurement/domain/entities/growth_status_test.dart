import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';

void main() {
  group('GrowthStatus.fromZScore', () {
    test('reads symmetric indicators with ±1 / ±2 SD bands', () {
      for (final indicator in [
        GrowthIndicator.weightForAge,
        GrowthIndicator.bmiForAge,
        GrowthIndicator.weightForLength,
        GrowthIndicator.weightForHeight,
        GrowthIndicator.armCircumferenceForAge,
        GrowthIndicator.tricepsSkinfoldForAge,
        GrowthIndicator.subscapularSkinfoldForAge,
      ]) {
        expect(
          GrowthStatus.fromZScore(0, indicator: indicator),
          GrowthStatus.normal,
        );
        expect(
          GrowthStatus.fromZScore(-0.99, indicator: indicator),
          GrowthStatus.normal,
        );
        expect(
          GrowthStatus.fromZScore(1.0, indicator: indicator),
          GrowthStatus.watch,
        );
        expect(
          GrowthStatus.fromZScore(-1.97, indicator: indicator),
          GrowthStatus.watch,
        );
        expect(
          GrowthStatus.fromZScore(2.0, indicator: indicator),
          GrowthStatus.alert,
        );
        expect(
          GrowthStatus.fromZScore(-3.5, indicator: indicator),
          GrowthStatus.alert,
        );
      }
    });

    test('keeps default (null indicator) symmetric at ±1 / ±2 SD', () {
      expect(GrowthStatus.fromZScore(0.5), GrowthStatus.normal);
      expect(GrowthStatus.fromZScore(1.2), GrowthStatus.watch);
      expect(GrowthStatus.fromZScore(-1.2), GrowthStatus.watch);
      expect(GrowthStatus.fromZScore(2.5), GrowthStatus.alert);
      expect(GrowthStatus.fromZScore(-2.5), GrowthStatus.alert);
    });

    test(
      'reads lengthForAge as normal above -1 SD (including tall children)',
      () {
        expect(
          GrowthStatus.fromZScore(2.5, indicator: GrowthIndicator.lengthForAge),
          GrowthStatus.normal,
        );
        expect(
          GrowthStatus.fromZScore(1.5, indicator: GrowthIndicator.lengthForAge),
          GrowthStatus.normal,
        );
        expect(
          GrowthStatus.fromZScore(0.0, indicator: GrowthIndicator.lengthForAge),
          GrowthStatus.normal,
        );
        expect(
          GrowthStatus.fromZScore(
            -1.0,
            indicator: GrowthIndicator.lengthForAge,
          ),
          GrowthStatus.watch,
        );
        expect(
          GrowthStatus.fromZScore(
            -1.5,
            indicator: GrowthIndicator.lengthForAge,
          ),
          GrowthStatus.watch,
        );
        expect(
          GrowthStatus.fromZScore(
            -2.0,
            indicator: GrowthIndicator.lengthForAge,
          ),
          GrowthStatus.alert,
        );
        expect(
          GrowthStatus.fromZScore(
            -2.5,
            indicator: GrowthIndicator.lengthForAge,
          ),
          GrowthStatus.alert,
        );
      },
    );

    test('reads headCircumferenceForAge as normal inside ±2 SD', () {
      expect(
        GrowthStatus.fromZScore(
          -1.8,
          indicator: GrowthIndicator.headCircumferenceForAge,
        ),
        GrowthStatus.normal,
      );
      expect(
        GrowthStatus.fromZScore(
          1.8,
          indicator: GrowthIndicator.headCircumferenceForAge,
        ),
        GrowthStatus.normal,
      );
      expect(
        GrowthStatus.fromZScore(
          -2.0,
          indicator: GrowthIndicator.headCircumferenceForAge,
        ),
        GrowthStatus.alert,
      );
      expect(
        GrowthStatus.fromZScore(
          2.0,
          indicator: GrowthIndicator.headCircumferenceForAge,
        ),
        GrowthStatus.alert,
      );
    });
  });
}
