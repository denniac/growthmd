import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/presentation/models/z_score_reference_band.dart';

void main() {
  group('ZScoreReferenceBand.all', () {
    test('has five intervals, low to high', () {
      expect(ZScoreReferenceBand.all, hasLength(5));
      expect(ZScoreReferenceBand.all.map((band) => band.rangeLabel).toList(), [
        '< -2',
        '-2 a -1',
        '-1 a +1',
        '+1 a +2',
        '> +2',
      ]);
    });

    test('labels each interval with the word the reference reads it as', () {
      expect(ZScoreReferenceBand.all.map((band) => band.label).toList(), [
        'Bajo',
        'Vigilar',
        'Normal',
        'Vigilar',
        'Alto',
      ]);
    });

    test('is symmetric around the median', () {
      final bands = ZScoreReferenceBand.all;

      expect(bands[0].status, GrowthStatus.alert);
      expect(bands[1].status, GrowthStatus.watch);
      expect(bands[2].status, GrowthStatus.normal);
      expect(bands[3].status, GrowthStatus.watch);
      expect(bands[4].status, GrowthStatus.alert);
    });

    test('is built from the GrowthStatus thresholds, not its own numbers', () {
      final watch = GrowthStatus.watchThreshold;
      final alert = GrowthStatus.alertThreshold;

      String bound(double value) => value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toString();

      expect(
        ZScoreReferenceBand.all[1].rangeLabel,
        '-${bound(alert)} a -${bound(watch)}',
      );
      expect(
        ZScoreReferenceBand.all[3].rangeLabel,
        '+${bound(watch)} a +${bound(alert)}',
      );
    });
  });
}
