import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/data/services/who_standard_json_data_source.dart';
import 'package:growthmd/data/repositories/who_standard_repository_impl.dart';
import 'package:growthmd/domain/calculators/growth_calculator.dart';
import 'package:growthmd/domain/calculators/lms_calculator.dart';
import 'package:growthmd/domain/calculators/percentile_calculator.dart';
import 'package:growthmd/domain/models/growth_indicator.dart';
import 'package:growthmd/domain/models/measurements.dart';
import 'package:growthmd/domain/models/patient_profile.dart';
import 'package:growthmd/domain/models/patient.dart';

/// WHO Child Growth Standards validation suite (W6, PRD NFR-009 / AC-010).
///
/// Post-W6 audit (OQ-4) validation tolerances:
/// - Z-score against WHO Expanded XLSX SD tables: `±0.004` SD (tightened 2.5x
///   from `±0.01` SD). Across all 18 official WHO Expanded XLSX tables
///   (250,434 SD cells), the maximum quantization residual from WHO's 3-decimal
///   SD rounding is `0.003048` SD (`weightForLength`, male, `45.6 cm`, `SD3neg`).
/// - Percentile against WHO Expanded XLSX SD tables: `±0.1` percentile points
///   (retained because WHO's 3-decimal `SD0` rounding produces up to `0.081970`
///   percentile points of residual at `weightForLength`, male, `46.4 cm`).
/// - Unrounded calculation engine (`LMSCalculator` + `PercentileCalculator`):
///   separately verified to `±1e-12` SD and `±1e-5` percentile points.
const double _zTolerance = 0.004;
const double _percentileTolerance = 0.1;
const double _exactZTolerance = 1e-12;
const double _exactPercentileTolerance = 1e-5;

const String _assetPath = 'assets/data/who_standards.min.json';

final class _DiskAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key != _assetPath) {
      throw FlutterError('Unexpected asset key: $key');
    }

    final text = File(_assetPath).readAsStringSync();
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
  }
}

typedef _SdSample = ({
  Sex sex,
  double position,
  double sd4Neg,
  double sd3Neg,
  double sd2Neg,
  double sd0,
  double sd2,
  double sd3,
  double sd4,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const lms = LMSCalculator();
  const percentiles = PercentileCalculator();

  late WhoStandardRepositoryImpl repository;
  late GrowthCalculator calculator;

  setUp(() {
    repository = WhoStandardRepositoryImpl(
      WhoStandardJsonDataSource(bundle: _DiskAssetBundle()),
    );
    calculator = GrowthCalculator(repository);
  });

  Future<void> verifyIndicatorSamples(
    GrowthIndicator indicator,
    List<_SdSample> samples,
  ) async {
    for (final sample in samples) {
      final row = (await repository.getStandards(
        indicator: indicator,
        sex: sample.sex,
        position: sample.position,
      )).single;

      final checks = [
        (value: sample.sd4Neg, expectedZ: -4.0),
        (value: sample.sd3Neg, expectedZ: -3.0),
        (value: sample.sd2Neg, expectedZ: -2.0),
        (value: sample.sd0, expectedZ: 0.0),
        (value: sample.sd2, expectedZ: 2.0),
        (value: sample.sd3, expectedZ: 3.0),
        (value: sample.sd4, expectedZ: 4.0),
      ];

      for (final check in checks) {
        final actualZ = lms.calculateZScore(
          value: check.value,
          l: row.l,
          m: row.m,
          s: row.s,
          restrictTails: indicator.usesRestrictedLms,
        );
        final actualPct = percentiles.fromZScore(actualZ);
        final expectedPct = percentiles.fromZScore(check.expectedZ);

        expect(
          actualZ,
          closeTo(check.expectedZ, _zTolerance),
          reason:
              '${indicator.name} ${sample.sex.name} pos=${sample.position} '
              'value=${check.value} expected z=${check.expectedZ}',
        );
        expect(
          actualPct,
          closeTo(expectedPct, _percentileTolerance),
          reason:
              '${indicator.name} ${sample.sex.name} pos=${sample.position} '
              'value=${check.value} expected P=$expectedPct',
        );
      }
    }
  }

  group('WHO Expanded official SD validation across all 9 indicators', () {
    test('weightForAge matches WHO Expanded tables (0..1856 days)', () async {
      await verifyIndicatorSamples(GrowthIndicator.weightForAge, const [
        (
          sex: Sex.male,
          position: 0,
          sd4Neg: 1.701,
          sd3Neg: 2.08,
          sd2Neg: 2.459,
          sd0: 3.346,
          sd2: 4.419,
          sd3: 5.031,
          sd4: 5.642,
        ),
        (
          sex: Sex.male,
          position: 7,
          sd4Neg: 1.812,
          sd3Neg: 2.195,
          sd2Neg: 2.579,
          sd0: 3.488,
          sd2: 4.609,
          sd3: 5.257,
          sd4: 5.905,
        ),
        (
          sex: Sex.male,
          position: 15,
          sd4Neg: 2.02,
          sd3Neg: 2.426,
          sd2Neg: 2.833,
          sd0: 3.796,
          sd2: 4.983,
          sd3: 5.671,
          sd4: 6.358,
        ),
        (
          sex: Sex.male,
          position: 45,
          sd4Neg: 2.872,
          sd3Neg: 3.37,
          sd2Neg: 3.869,
          sd0: 5.04,
          sd2: 6.475,
          sd3: 7.303,
          sd4: 8.131,
        ),
        (
          sex: Sex.male,
          position: 183,
          sd4Neg: 4.993,
          sd3Neg: 5.675,
          sd2Neg: 6.357,
          sd0: 7.939,
          sd2: 9.855,
          sd3: 10.956,
          sd4: 12.057,
        ),
        (
          sex: Sex.male,
          position: 365,
          sd4Neg: 6.111,
          sd3Neg: 6.926,
          sd2Neg: 7.741,
          sd0: 9.646,
          sd2: 11.983,
          sd3: 13.341,
          sd4: 14.7,
        ),
        (
          sex: Sex.male,
          position: 548,
          sd4Neg: 6.901,
          sd3Neg: 7.827,
          sd2Neg: 8.753,
          sd0: 10.939,
          sd2: 13.657,
          sd3: 15.253,
          sd4: 16.85,
        ),
        (
          sex: Sex.male,
          position: 730,
          sd4Neg: 7.59,
          sd3Neg: 8.63,
          sd2Neg: 9.67,
          sd0: 12.148,
          sd2: 15.272,
          sd3: 17.128,
          sd4: 18.984,
        ),
        (
          sex: Sex.male,
          position: 731,
          sd4Neg: 7.593,
          sd3Neg: 8.634,
          sd2Neg: 9.675,
          sd0: 12.155,
          sd2: 15.281,
          sd3: 17.139,
          sd4: 18.996,
        ),
        (
          sex: Sex.male,
          position: 1826,
          sd4Neg: 10.671,
          sd3Neg: 12.369,
          sd2Neg: 14.067,
          sd0: 18.335,
          sd2: 24.163,
          sd3: 27.861,
          sd4: 31.56,
        ),
        (
          sex: Sex.male,
          position: 1856,
          sd4Neg: 10.742,
          sd3Neg: 12.459,
          sd2Neg: 14.175,
          sd0: 18.497,
          sd2: 24.411,
          sd3: 28.171,
          sd4: 31.931,
        ),
        (
          sex: Sex.female,
          position: 0,
          sd4Neg: 1.671,
          sd3Neg: 2.033,
          sd2Neg: 2.395,
          sd0: 3.232,
          sd2: 4.23,
          sd3: 4.793,
          sd4: 5.356,
        ),
        (
          sex: Sex.female,
          position: 15,
          sd4Neg: 1.91,
          sd3Neg: 2.297,
          sd2Neg: 2.683,
          sd0: 3.606,
          sd2: 4.758,
          sd3: 5.431,
          sd4: 6.104,
        ),
        (
          sex: Sex.female,
          position: 365,
          sd4Neg: 5.505,
          sd3Neg: 6.273,
          sd2Neg: 7.041,
          sd0: 8.946,
          sd2: 11.506,
          sd3: 13.114,
          sd4: 14.721,
        ),
        (
          sex: Sex.female,
          position: 730,
          sd4Neg: 7.094,
          sd3Neg: 8.064,
          sd2Neg: 9.033,
          sd0: 11.474,
          sd2: 14.841,
          sd3: 17.008,
          sd4: 19.175,
        ),
        (
          sex: Sex.female,
          position: 731,
          sd4Neg: 7.098,
          sd3Neg: 8.068,
          sd2Neg: 9.039,
          sd0: 11.481,
          sd2: 14.85,
          sd3: 17.019,
          sd4: 19.188,
        ),
        (
          sex: Sex.female,
          position: 1856,
          sd4Neg: 10.436,
          sd3Neg: 12.145,
          sd2Neg: 13.854,
          sd0: 18.389,
          sd2: 25.19,
          sd3: 29.903,
          sd4: 34.616,
        ),
      ]);
    });

    test('lengthForAge matches WHO Expanded tables (0..1856 days)', () async {
      await verifyIndicatorSamples(GrowthIndicator.lengthForAge, const [
        (
          sex: Sex.male,
          position: 0,
          sd4Neg: 42.312,
          sd3Neg: 44.205,
          sd2Neg: 46.098,
          sd0: 49.884,
          sd2: 53.67,
          sd3: 55.564,
          sd4: 57.457,
        ),
        (
          sex: Sex.male,
          position: 15,
          sd4Neg: 44.844,
          sd3Neg: 46.757,
          sd2Neg: 48.671,
          sd0: 52.498,
          sd2: 56.325,
          sd3: 58.238,
          sd4: 60.152,
        ),
        (
          sex: Sex.male,
          position: 365,
          sd4Neg: 66.235,
          sd3Neg: 68.611,
          sd2Neg: 70.987,
          sd0: 75.739,
          sd2: 80.491,
          sd3: 82.867,
          sd4: 85.243,
        ),
        (
          sex: Sex.male,
          position: 730,
          sd4Neg: 75.583,
          sd3Neg: 78.638,
          sd2Neg: 81.693,
          sd0: 87.802,
          sd2: 93.911,
          sd3: 96.966,
          sd4: 100.02,
        ),
        (
          sex: Sex.male,
          position: 731,
          sd4Neg: 74.904,
          sd3Neg: 77.961,
          sd2Neg: 81.017,
          sd0: 87.13,
          sd2: 93.243,
          sd3: 96.3,
          sd4: 99.356,
        ),
        (
          sex: Sex.male,
          position: 1856,
          sd4Neg: 91.819,
          sd3Neg: 96.488,
          sd2Neg: 101.158,
          sd0: 110.497,
          sd2: 119.836,
          sd3: 124.506,
          sd4: 129.175,
        ),
        (
          sex: Sex.female,
          position: 0,
          sd4Neg: 41.697,
          sd3Neg: 43.56,
          sd2Neg: 45.422,
          sd0: 49.148,
          sd2: 52.873,
          sd3: 54.736,
          sd4: 56.598,
        ),
        (
          sex: Sex.female,
          position: 15,
          sd4Neg: 44.027,
          sd3Neg: 45.933,
          sd2Neg: 47.839,
          sd0: 51.651,
          sd2: 55.463,
          sd3: 57.369,
          sd4: 59.275,
        ),
        (
          sex: Sex.female,
          position: 365,
          sd4Neg: 63.706,
          sd3Neg: 66.281,
          sd2Neg: 68.856,
          sd0: 74.005,
          sd2: 79.154,
          sd3: 81.729,
          sd4: 84.303,
        ),
        (
          sex: Sex.female,
          position: 730,
          sd4Neg: 73.499,
          sd3Neg: 76.725,
          sd2Neg: 79.95,
          sd0: 86.401,
          sd2: 92.851,
          sd3: 96.077,
          sd4: 99.302,
        ),
        (
          sex: Sex.female,
          position: 731,
          sd4Neg: 72.822,
          sd3Neg: 76.049,
          sd2Neg: 79.276,
          sd0: 85.73,
          sd2: 92.184,
          sd3: 95.411,
          sd4: 98.637,
        ),
        (
          sex: Sex.female,
          position: 1856,
          sd4Neg: 90.771,
          sd3Neg: 95.562,
          sd2Neg: 100.353,
          sd0: 109.935,
          sd2: 119.517,
          sd3: 124.308,
          sd4: 129.099,
        ),
      ]);
    });

    test('bmiForAge matches WHO Expanded tables (0..1856 days)', () async {
      await verifyIndicatorSamples(GrowthIndicator.bmiForAge, const [
        (
          sex: Sex.male,
          position: 0,
          sd4Neg: 9.235,
          sd3Neg: 10.184,
          sd2Neg: 11.133,
          sd0: 13.407,
          sd2: 16.326,
          sd3: 18.1,
          sd4: 19.874,
        ),
        (
          sex: Sex.male,
          position: 15,
          sd4Neg: 9.047,
          sd3Neg: 10.162,
          sd2Neg: 11.277,
          sd0: 13.717,
          sd2: 16.447,
          sd3: 17.923,
          sd4: 19.399,
        ),
        (
          sex: Sex.male,
          position: 365,
          sd4Neg: 12.333,
          sd3Neg: 13.359,
          sd2Neg: 14.385,
          sd0: 16.799,
          sd2: 19.827,
          sd3: 21.635,
          sd4: 23.444,
        ),
        (
          sex: Sex.male,
          position: 730,
          sd4Neg: 11.759,
          sd3Neg: 12.664,
          sd2Neg: 13.57,
          sd0: 15.736,
          sd2: 18.536,
          sd3: 20.26,
          sd4: 21.983,
        ),
        (
          sex: Sex.male,
          position: 731,
          sd4Neg: 11.952,
          sd3Neg: 12.879,
          sd2Neg: 13.806,
          sd0: 16.019,
          sd2: 18.868,
          sd3: 20.615,
          sd4: 22.362,
        ),
        (
          sex: Sex.male,
          position: 1856,
          sd4Neg: 11.007,
          sd3Neg: 11.943,
          sd2Neg: 12.88,
          sd0: 15.184,
          sd2: 18.304,
          sd3: 20.307,
          sd4: 22.311,
        ),
        (
          sex: Sex.female,
          position: 0,
          sd4Neg: 9.154,
          sd3Neg: 10.122,
          sd2Neg: 11.091,
          sd0: 13.336,
          sd2: 16.071,
          sd3: 17.657,
          sd4: 19.242,
        ),
        (
          sex: Sex.female,
          position: 15,
          sd4Neg: 8.71,
          sd3Neg: 9.863,
          sd2Neg: 11.017,
          sd0: 13.517,
          sd2: 16.276,
          sd3: 17.752,
          sd4: 19.228,
        ),
        (
          sex: Sex.female,
          position: 365,
          sd4Neg: 11.637,
          sd3Neg: 12.715,
          sd2Neg: 13.794,
          sd0: 16.358,
          sd2: 19.62,
          sd3: 21.591,
          sd4: 23.561,
        ),
        (
          sex: Sex.female,
          position: 730,
          sd4Neg: 11.181,
          sd3Neg: 12.137,
          sd2Neg: 13.092,
          sd0: 15.405,
          sd2: 18.449,
          sd3: 20.349,
          sd4: 22.248,
        ),
        (
          sex: Sex.female,
          position: 731,
          sd4Neg: 11.408,
          sd3Neg: 12.379,
          sd2Neg: 13.349,
          sd0: 15.688,
          sd2: 18.74,
          sd3: 20.631,
          sd4: 22.521,
        ),
        (
          sex: Sex.female,
          position: 1856,
          sd4Neg: 10.587,
          sd3Neg: 11.635,
          sd2Neg: 12.683,
          sd0: 15.28,
          sd2: 18.82,
          sd3: 21.097,
          sd4: 23.374,
        ),
      ]);
    });

    test(
      'headCircumferenceForAge matches WHO Expanded tables (0..1856 days)',
      () async {
        await verifyIndicatorSamples(
          GrowthIndicator.headCircumferenceForAge,
          const [
            (
              sex: Sex.male,
              position: 0,
              sd4Neg: 29.381,
              sd3Neg: 30.651,
              sd2Neg: 31.921,
              sd0: 34.462,
              sd2: 37.002,
              sd3: 38.273,
              sd4: 39.543,
            ),
            (
              sex: Sex.male,
              position: 15,
              sd4Neg: 31.293,
              sd3Neg: 32.461,
              sd2Neg: 33.629,
              sd0: 35.965,
              sd2: 38.301,
              sd3: 39.47,
              sd4: 40.638,
            ),
            (
              sex: Sex.male,
              position: 365,
              sd4Neg: 40.925,
              sd3Neg: 42.21,
              sd2Neg: 43.494,
              sd0: 46.064,
              sd2: 48.633,
              sd3: 49.918,
              sd4: 51.203,
            ),
            (
              sex: Sex.male,
              position: 730,
              sd4Neg: 42.805,
              sd3Neg: 44.166,
              sd2Neg: 45.527,
              sd0: 48.249,
              sd2: 50.972,
              sd3: 52.333,
              sd4: 53.694,
            ),
            (
              sex: Sex.male,
              position: 1856,
              sd4Neg: 44.788,
              sd3Neg: 46.285,
              sd2Neg: 47.781,
              sd0: 50.775,
              sd2: 53.769,
              sd3: 55.266,
              sd4: 56.763,
            ),
            (
              sex: Sex.female,
              position: 0,
              sd4Neg: 29.141,
              sd3Neg: 30.326,
              sd2Neg: 31.51,
              sd0: 33.879,
              sd2: 36.247,
              sd3: 37.432,
              sd4: 38.616,
            ),
            (
              sex: Sex.female,
              position: 15,
              sd4Neg: 30.732,
              sd3Neg: 31.879,
              sd2Neg: 33.027,
              sd0: 35.321,
              sd2: 37.616,
              sd3: 38.763,
              sd4: 39.91,
            ),
            (
              sex: Sex.female,
              position: 365,
              sd4Neg: 39.458,
              sd3Neg: 40.817,
              sd2Neg: 42.176,
              sd0: 44.894,
              sd2: 47.612,
              sd3: 48.971,
              sd4: 50.33,
            ),
            (
              sex: Sex.female,
              position: 730,
              sd4Neg: 41.598,
              sd3Neg: 42.993,
              sd2Neg: 44.389,
              sd0: 47.18,
              sd2: 49.971,
              sd3: 51.367,
              sd4: 52.762,
            ),
            (
              sex: Sex.female,
              position: 1856,
              sd4Neg: 44.273,
              sd3Neg: 45.696,
              sd2Neg: 47.119,
              sd0: 49.965,
              sd2: 52.811,
              sd3: 54.234,
              sd4: 55.657,
            ),
          ],
        );
      },
    );

    test(
      'armCircumferenceForAge matches WHO Expanded tables (91..1856 days)',
      () async {
        await verifyIndicatorSamples(
          GrowthIndicator.armCircumferenceForAge,
          const [
            (
              sex: Sex.male,
              position: 91,
              sd4Neg: 9.763,
              sd3Neg: 10.658,
              sd2Neg: 11.554,
              sd0: 13.478,
              sd2: 15.585,
              sd3: 16.709,
              sd4: 17.833,
            ),
            (
              sex: Sex.male,
              position: 365,
              sd4Neg: 10.638,
              sd3Neg: 11.588,
              sd2Neg: 12.538,
              sd0: 14.645,
              sd2: 17.054,
              sd3: 18.383,
              sd4: 19.713,
            ),
            (
              sex: Sex.male,
              position: 1856,
              sd4Neg: 11.86,
              sd3Neg: 12.931,
              sd2Neg: 14.002,
              sd0: 16.551,
              sd2: 19.803,
              sd3: 21.773,
              sd4: 23.743,
            ),
            (
              sex: Sex.female,
              position: 91,
              sd4Neg: 9.37,
              sd3Neg: 10.218,
              sd2Neg: 11.066,
              sd0: 13.024,
              sd2: 15.402,
              sd3: 16.78,
              sd4: 18.158,
            ),
            (
              sex: Sex.female,
              position: 365,
              sd4Neg: 10.212,
              sd3Neg: 11.139,
              sd2Neg: 12.066,
              sd0: 14.206,
              sd2: 16.805,
              sd3: 18.312,
              sd4: 19.82,
            ),
            (
              sex: Sex.female,
              position: 1856,
              sd4Neg: 11.63,
              sd3Neg: 12.841,
              sd2Neg: 14.052,
              sd0: 16.9,
              sd2: 20.451,
              sd3: 22.551,
              sd4: 24.652,
            ),
          ],
        );
      },
    );

    test(
      'tricepsSkinfoldForAge matches WHO Expanded tables (91..1856 days)',
      () async {
        await verifyIndicatorSamples(
          GrowthIndicator.tricepsSkinfoldForAge,
          const [
            (
              sex: Sex.male,
              position: 91,
              sd4Neg: 4.858,
              sd3Neg: 5.931,
              sd2Neg: 7.004,
              sd0: 9.766,
              sd2: 13.612,
              sd3: 16.068,
              sd4: 18.525,
            ),
            (
              sex: Sex.male,
              position: 365,
              sd4Neg: 3.667,
              sd3Neg: 4.602,
              sd2Neg: 5.536,
              sd0: 8.105,
              sd2: 12.06,
              sd3: 14.807,
              sd4: 17.555,
            ),
            (
              sex: Sex.male,
              position: 1856,
              sd4Neg: 2.881,
              sd3Neg: 3.786,
              sd2Neg: 4.691,
              sd0: 7.558,
              sd2: 13.233,
              sd3: 18.249,
              sd4: 23.265,
            ),
            (
              sex: Sex.female,
              position: 91,
              sd4Neg: 4.427,
              sd3Neg: 5.607,
              sd2Neg: 6.787,
              sd0: 9.753,
              sd2: 13.695,
              sd3: 16.102,
              sd4: 18.509,
            ),
            (
              sex: Sex.female,
              position: 365,
              sd4Neg: 3.484,
              sd3Neg: 4.426,
              sd2Neg: 5.369,
              sd0: 8.005,
              sd2: 12.17,
              sd3: 15.125,
              sd4: 18.079,
            ),
            (
              sex: Sex.female,
              position: 1856,
              sd4Neg: 3.233,
              sd3Neg: 4.327,
              sd2Neg: 5.421,
              sd0: 8.853,
              sd2: 15.424,
              sd3: 20.979,
              sd4: 26.535,
            ),
          ],
        );
      },
    );

    test(
      'subscapularSkinfoldForAge matches WHO Expanded tables (91..1856 days)',
      () async {
        await verifyIndicatorSamples(
          GrowthIndicator.subscapularSkinfoldForAge,
          const [
            (
              sex: Sex.male,
              position: 91,
              sd4Neg: 4.006,
              sd3Neg: 4.785,
              sd2Neg: 5.564,
              sd0: 7.692,
              sd2: 11.017,
              sd3: 13.395,
              sd4: 15.773,
            ),
            (
              sex: Sex.male,
              position: 365,
              sd4Neg: 3.405,
              sd3Neg: 4.036,
              sd2Neg: 4.666,
              sd0: 6.457,
              sd2: 9.485,
              sd3: 11.848,
              sd4: 14.211,
            ),
            (
              sex: Sex.male,
              position: 1856,
              sd4Neg: 2.931,
              sd3Neg: 3.399,
              sd2Neg: 3.868,
              sd0: 5.352,
              sd2: 8.748,
              sd3: 12.891,
              sd4: 17.034,
            ),
            (
              sex: Sex.female,
              position: 91,
              sd4Neg: 3.764,
              sd3Neg: 4.611,
              sd2Neg: 5.458,
              sd0: 7.787,
              sd2: 11.422,
              sd3: 13.995,
              sd4: 16.569,
            ),
            (
              sex: Sex.female,
              position: 365,
              sd4Neg: 3.351,
              sd3Neg: 3.999,
              sd2Neg: 4.646,
              sd0: 6.514,
              sd2: 9.772,
              sd3: 12.394,
              sd4: 15.015,
            ),
            (
              sex: Sex.female,
              position: 1856,
              sd4Neg: 2.958,
              sd3Neg: 3.542,
              sd2Neg: 4.126,
              sd0: 6.089,
              sd2: 11.207,
              sd3: 18.695,
              sd4: 26.182,
            ),
          ],
        );
      },
    );

    test(
      'weightForLength matches WHO Expanded tables (45.0..110.0 cm)',
      () async {
        await verifyIndicatorSamples(GrowthIndicator.weightForLength, const [
          (
            sex: Sex.male,
            position: 45,
            sd4Neg: 1.71,
            sd3Neg: 1.877,
            sd2Neg: 2.043,
            sd0: 2.441,
            sd2: 2.951,
            sd3: 3.261,
            sd4: 3.571,
          ),
          (
            sex: Sex.male,
            position: 45.6,
            sd4Neg: 1.783,
            sd3Neg: 1.956,
            sd2Neg: 2.128,
            sd0: 2.541,
            sd2: 3.07,
            sd3: 3.391,
            sd4: 3.712,
          ),
          (
            sex: Sex.male,
            position: 46.4,
            sd4Neg: 1.88,
            sd3Neg: 2.061,
            sd2Neg: 2.242,
            sd0: 2.674,
            sd2: 3.228,
            sd3: 3.564,
            sd4: 3.899,
          ),
          (
            sex: Sex.male,
            position: 67.2,
            sd4Neg: 5.656,
            sd3Neg: 6.146,
            sd2Neg: 6.635,
            sd0: 7.783,
            sd2: 9.218,
            sd3: 10.071,
            sd4: 10.925,
          ),
          (
            sex: Sex.male,
            position: 110,
            sd4Neg: 13.007,
            sd3Neg: 14.211,
            sd2Neg: 15.414,
            sd0: 18.269,
            sd2: 21.888,
            sd3: 24.066,
            sd4: 26.244,
          ),
          (
            sex: Sex.female,
            position: 45,
            sd4Neg: 1.737,
            sd3Neg: 1.902,
            sd2Neg: 2.066,
            sd0: 2.461,
            sd2: 2.967,
            sd3: 3.275,
            sd4: 3.584,
          ),
          (
            sex: Sex.female,
            position: 67.2,
            sd4Neg: 5.331,
            sd3Neg: 5.841,
            sd2Neg: 6.351,
            sd0: 7.572,
            sd2: 9.144,
            sd3: 10.103,
            sd4: 11.062,
          ),
          (
            sex: Sex.female,
            position: 110,
            sd4Neg: 12.762,
            sd3Neg: 14.025,
            sd2Neg: 15.289,
            sd0: 18.332,
            sd2: 22.283,
            sd3: 24.708,
            sd4: 27.134,
          ),
        ]);
      },
    );

    test(
      'weightForHeight matches WHO Expanded tables (65.0..120.0 cm)',
      () async {
        await verifyIndicatorSamples(GrowthIndicator.weightForHeight, const [
          (
            sex: Sex.male,
            position: 65,
            sd4Neg: 5.401,
            sd3Neg: 5.868,
            sd2Neg: 6.335,
            sd0: 7.433,
            sd2: 8.804,
            sd3: 9.619,
            sd4: 10.435,
          ),
          (
            sex: Sex.male,
            position: 90.5,
            sd4Neg: 9.516,
            sd3Neg: 10.32,
            sd2Neg: 11.123,
            sd0: 13.004,
            sd2: 15.341,
            sd3: 16.725,
            sd4: 18.109,
          ),
          (
            sex: Sex.male,
            position: 120,
            sd4Neg: 15.52,
            sd3Neg: 17.072,
            sd2Neg: 18.624,
            sd0: 22.353,
            sd2: 27.167,
            sd3: 30.107,
            sd4: 33.048,
          ),
          (
            sex: Sex.female,
            position: 65,
            sd4Neg: 5.095,
            sd3Neg: 5.583,
            sd2Neg: 6.071,
            sd0: 7.24,
            sd2: 8.746,
            sd3: 9.664,
            sd4: 10.583,
          ),
          (
            sex: Sex.female,
            position: 90.5,
            sd4Neg: 9.052,
            sd3Neg: 9.9,
            sd2Neg: 10.747,
            sd0: 12.77,
            sd2: 15.36,
            sd3: 16.933,
            sd4: 18.506,
          ),
          (
            sex: Sex.female,
            position: 120,
            sd4Neg: 15.634,
            sd3Neg: 17.256,
            sd2Neg: 18.878,
            sd0: 22.817,
            sd2: 27.991,
            sd3: 31.199,
            sd4: 34.407,
          ),
        ]);
      },
    );
  });

  group('End-to-end GrowthCalculator validation against WHO Anthro cases', () {
    test(
      'newborn boy at day 15 with healthy weight (4.0 kg) is normal',
      () async {
        // Regression from monthly-snapping bug: snapping to month 0 scored
        // this healthy 15-day-old at z = +1.26 (VIGILAR). With WHO daily tables
        // (day 15: M = 3.796 kg) he sits near the median.
        final result = await calculator.calculate(
          measurements: const Measurements(
            weight: 4.0,
            height: 52.498,
            headCircumference: 35.965,
          ),
          profile: PatientProfile.fromBirthDate(
            sex: Sex.male,
            birthDate: DateTime.utc(2025, 1, 1),
            measurementDate: DateTime.utc(2025, 1, 16),
          ),
        );

        final wfa = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.weightForAge,
        );
        final lfa = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.lengthForAge,
        );
        final hcfa = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.headCircumferenceForAge,
        );

        expect(wfa.zScore, closeTo(0.3747, _zTolerance));
        expect(lfa.zScore, closeTo(0.0, _zTolerance));
        expect(hcfa.zScore, closeTo(0.0, _zTolerance));
        expect(wfa.referencePosition, closeTo(15 / 30.4375, 1e-12));
      },
    );

    test(
      'extreme BMI (+4 SD) at day 365 uses WHO SD23 restricted tail',
      () async {
        // Boy day 365: height 75.739 cm (0.75739 m) -> weight for BMI SD4 (23.444)
        // is 23.444 * 0.75739^2 = 13.448 kg (which is close to WFA SD3 13.341).
        final result = await calculator.calculate(
          measurements: const Measurements(
            weight: 13.448,
            height: 75.739,
            headCircumference: 49.918, // SD3 at day 365
          ),
          profile: PatientProfile.fromBirthDate(
            sex: Sex.male,
            birthDate: DateTime.utc(2024, 1, 1),
            measurementDate: DateTime.utc(2024, 12, 31),
          ),
        );

        final bmi = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.bmiForAge,
        );
        final wfa = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.weightForAge,
        );
        final hcfa = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.headCircumferenceForAge,
        );

        expect(bmi.zScore, closeTo(4.0, _zTolerance));
        expect(wfa.zScore, closeTo(3.0784, _zTolerance));
        expect(hcfa.zScore, closeTo(3.0, _zTolerance));
      },
    );

    test(
      'day 730 vs day 731 scores exact recumbent vs standing medians',
      () async {
        final day730 = await calculator.calculate(
          measurements: const Measurements(weight: 11.474, height: 86.401),
          profile: PatientProfile.fromBirthDate(
            sex: Sex.female,
            birthDate: DateTime.utc(2023, 1, 1),
            measurementDate: DateTime.utc(2024, 12, 31),
          ),
        );
        final day731 = await calculator.calculate(
          measurements: const Measurements(weight: 11.481, height: 85.73),
          profile: PatientProfile.fromBirthDate(
            sex: Sex.female,
            birthDate: DateTime.utc(2023, 1, 1),
            measurementDate: DateTime.utc(2025, 1, 1),
          ),
        );

        double zFor(List<dynamic> points, GrowthIndicator indicator) =>
            points.firstWhere((p) => p.indicator == indicator).zScore as double;

        expect(
          zFor(day730.points, GrowthIndicator.weightForAge),
          closeTo(0.0, _zTolerance),
        );
        expect(
          zFor(day730.points, GrowthIndicator.lengthForAge),
          closeTo(0.0, _zTolerance),
        );
        expect(
          zFor(day730.points, GrowthIndicator.bmiForAge),
          closeTo(-0.0267, _zTolerance),
        );

        expect(
          zFor(day731.points, GrowthIndicator.weightForAge),
          closeTo(0.0, _zTolerance),
        );
        expect(
          zFor(day731.points, GrowthIndicator.lengthForAge),
          closeTo(0.0, _zTolerance),
        );
        expect(
          zFor(day731.points, GrowthIndicator.bmiForAge),
          closeTo(-0.0506, _zTolerance),
        );
      },
    );

    test(
      'day 1856 upper bound computes all four age-based indicators',
      () async {
        final result = await calculator.calculate(
          measurements: const Measurements(
            weight: 18.389,
            height: 109.935,
            headCircumference: 49.965,
          ),
          profile: PatientProfile.fromBirthDate(
            sex: Sex.female,
            birthDate: DateTime.utc(2020, 1, 1),
            measurementDate: DateTime.utc(2025, 1, 30),
          ),
        );

        expect(result.profile.age.days, 1856);
        final wfa = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.weightForAge,
        );
        final lfa = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.lengthForAge,
        );
        final bmi = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.bmiForAge,
        );
        final hcfa = result.points.firstWhere(
          (p) => p.indicator == GrowthIndicator.headCircumferenceForAge,
        );

        expect(wfa.zScore, closeTo(0.0, _zTolerance));
        expect(lfa.zScore, closeTo(0.0, _zTolerance));
        expect(bmi.zScore, closeTo(-0.0430, _zTolerance));
        expect(hcfa.zScore, closeTo(0.0, _zTolerance));
      },
    );
  });

  group('Exact engine precision (unrounded LMS + normal CDF)', () {
    test(
      'unrounded LMS and SD23 roundtrip holds to 1e-12 SD across all 9 indicators',
      () async {
        const positionsByIndicator = <GrowthIndicator, List<double>>{
          GrowthIndicator.weightForAge: [0, 365, 730, 731, 1856],
          GrowthIndicator.lengthForAge: [0, 365, 730, 731, 1856],
          GrowthIndicator.bmiForAge: [0, 365, 730, 731, 1856],
          GrowthIndicator.headCircumferenceForAge: [0, 365, 730, 731, 1856],
          GrowthIndicator.armCircumferenceForAge: [91, 365, 1856],
          GrowthIndicator.tricepsSkinfoldForAge: [91, 365, 1856],
          GrowthIndicator.subscapularSkinfoldForAge: [91, 365, 1856],
          GrowthIndicator.weightForLength: [45, 45.6, 46.4, 67.2, 110],
          GrowthIndicator.weightForHeight: [65, 90.5, 120],
        };

        for (final indicator in GrowthIndicator.values) {
          final positions = positionsByIndicator[indicator]!;
          for (final sex in Sex.values) {
            for (final position in positions) {
              final row = (await repository.getStandards(
                indicator: indicator,
                sex: sex,
                position: position,
              )).single;

              for (final expectedZ in [-4.0, -3.0, -2.0, 0.0, 2.0, 3.0, 4.0]) {
                final double exactValue;
                if (indicator.usesRestrictedLms && expectedZ == 4.0) {
                  final sd3Pos = lms.calculateValue(
                    zScore: 3,
                    l: row.l,
                    m: row.m,
                    s: row.s,
                  );
                  final sd2Pos = lms.calculateValue(
                    zScore: 2,
                    l: row.l,
                    m: row.m,
                    s: row.s,
                  );
                  exactValue = sd3Pos + (sd3Pos - sd2Pos);
                } else if (indicator.usesRestrictedLms && expectedZ == -4.0) {
                  final sd3Neg = lms.calculateValue(
                    zScore: -3,
                    l: row.l,
                    m: row.m,
                    s: row.s,
                  );
                  final sd2Neg = lms.calculateValue(
                    zScore: -2,
                    l: row.l,
                    m: row.m,
                    s: row.s,
                  );
                  exactValue = sd3Neg - (sd2Neg - sd3Neg);
                } else {
                  exactValue = lms.calculateValue(
                    zScore: expectedZ,
                    l: row.l,
                    m: row.m,
                    s: row.s,
                  );
                }

                final actualZ = lms.calculateZScore(
                  value: exactValue,
                  l: row.l,
                  m: row.m,
                  s: row.s,
                  restrictTails: indicator.usesRestrictedLms,
                );

                expect(
                  actualZ,
                  closeTo(expectedZ, _exactZTolerance),
                  reason:
                      '${indicator.name} ${sex.name} pos=$position '
                      'z=$expectedZ',
                );
              }
            }
          }
        }
      },
    );

    test(
      'normal CDF percentile conversion matches exact values within 1e-5 percentile points',
      () {
        const referencePercentiles = [
          (z: -4.0, pct: 0.003167124183),
          (z: -3.0, pct: 0.134989803163),
          (z: -2.0, pct: 2.275013194818),
          (z: -1.0, pct: 15.865525393146),
          (z: 0.0, pct: 50.000000000000),
          (z: 1.0, pct: 84.134474606854),
          (z: 2.0, pct: 97.724986805182),
          (z: 3.0, pct: 99.865010196837),
          (z: 4.0, pct: 99.996832875817),
        ];

        for (final entry in referencePercentiles) {
          expect(
            percentiles.fromZScore(entry.z),
            closeTo(entry.pct, _exactPercentileTolerance),
            reason: 'z=${entry.z}',
          );
        }
      },
    );
  });
}
