import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';

void main() {
  group('GrowthStatus.fromZScore', () {
    test('reads a child on the median as normal', () {
      expect(GrowthStatus.fromZScore(0), GrowthStatus.normal);
      expect(GrowthStatus.fromZScore(0.5), GrowthStatus.normal);
      expect(GrowthStatus.fromZScore(-0.99), GrowthStatus.normal);
    });

    test('reads one to two deviations as watch', () {
      expect(GrowthStatus.fromZScore(1), GrowthStatus.watch);
      expect(GrowthStatus.fromZScore(-1.97), GrowthStatus.watch);
      expect(GrowthStatus.fromZScore(1.99), GrowthStatus.watch);
    });

    test('reads two or more deviations as alert', () {
      expect(GrowthStatus.fromZScore(2), GrowthStatus.alert);
      expect(GrowthStatus.fromZScore(-17.36), GrowthStatus.alert);
    });

    test(
      'is symmetric, because the sign is already reported as a signed z',
      () {
        for (final zScore in [0.4, 1.2, 3.5]) {
          expect(
            GrowthStatus.fromZScore(zScore),
            GrowthStatus.fromZScore(-zScore),
            reason: 'a deviation of $zScore must read the same on both sides',
          );
        }
      },
    );
  });
}
