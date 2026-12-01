import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/adapter/datasources/who_standard_json_data_source.dart';
import 'package:growthmd/features/measurement/adapter/repositories/who_standard_repository_impl.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Serves an in-memory asset content, so the data source can be exercised
/// without depending on the Flutter asset bundle.
final class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this._assets);

  final Map<String, String> _assets;

  @override
  Future<ByteData> load(String key) async {
    final content = _assets[key];

    if (content == null) {
      throw FlutterError('Asset not found: $key');
    }

    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }
}

const String _assetPath = 'assets/data/who_standards.min.json';

/// Every key published in the asset, with a representative position on its
/// axis: days for the age-based standards, centimeters for weight-for-length
/// and weight-for-height.
///
/// The data source works on raw asset keys. Mapping domain indicators onto
/// them is the repository's job, covered by the last group.
const Map<String, double> _assetCoverage = {
  'weightForAge': 365,
  'lengthHeightForAge': 365,
  'bmiForAge': 365,
  'headCircumferenceForAge': 365,
  'armCircumferenceForAge': 365,
  'tricepsSkinfoldForAge': 365,
  'subscapularSkinfoldForAge': 365,
  'weightForLength': 50,
  'weightForHeight': 90,
};

String _realAsset() => File(_assetPath).readAsStringSync();

Map<String, dynamic> _realAssetKeys() =>
    jsonDecode(_realAsset()) as Map<String, dynamic>;

WhoStandardJsonDataSource _sourceWith(Map<String, String> assets) =>
    WhoStandardJsonDataSource(bundle: _FakeAssetBundle(assets));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('getLms against the bundled WHO asset', () {
    late WhoStandardJsonDataSource dataSource;

    setUp(() {
      dataSource = _sourceWith({_assetPath: _realAsset()});
    });

    test('the asset publishes exactly the keys this suite expects', () {
      expect(
        _realAssetKeys().keys.toSet(),
        _assetCoverage.keys.toSet(),
        reason: 'the WHO asset keys changed, update the mappings and tests',
      );
    });

    test('resolves every indicator for both sexes', () async {
      for (final entry in _assetCoverage.entries) {
        for (final sex in ['female', 'male']) {
          final rows = await dataSource.getLms(
            indicator: entry.key,
            sex: sex,
            position: entry.value,
          );

          expect(
            rows,
            isNotEmpty,
            reason: '${entry.key}/$sex returned no standard rows',
          );
        }
      }
    });

    test('resolves length-for-age through the combined WHO key', () async {
      // Regression: the asset publishes a single "lengthHeightForAge" table, so
      // the length indicator used to resolve to a key that does not exist.
      final rows = await dataSource.getLms(
        indicator: 'lengthHeightForAge',
        sex: 'female',
        position: 365,
      );

      expect(rows, hasLength(1));
      expect(rows.single.position, 365);
    });

    test('covers every single day 0..1856 for weight-for-age', () async {
      for (var day = 0; day <= 1856; day++) {
        final rows = await dataSource.getLms(
          indicator: 'weightForAge',
          sex: 'male',
          position: day.toDouble(),
        );

        expect(rows, hasLength(1), reason: 'no row at day $day');
        expect(rows.single.position, day.toDouble());
      }
    });

    test('covers the full 0.1 cm length range of weight-for-length', () async {
      for (final length in [45.0, 67.2, 85.3, 110.0]) {
        final rows = await dataSource.getLms(
          indicator: 'weightForLength',
          sex: 'female',
          position: length,
        );

        expect(rows, hasLength(1), reason: 'no row at $length cm');
        expect(rows.single.position, length);
      }
    });

    test('covers the full 0.1 cm height range of weight-for-height', () async {
      for (final height in [65.0, 90.5, 120.0]) {
        final rows = await dataSource.getLms(
          indicator: 'weightForHeight',
          sex: 'male',
          position: height,
        );

        expect(rows, hasLength(1), reason: 'no row at $height cm');
        expect(rows.single.position, height);
      }
    });

    test('resolves arm circumference from day 91 onward', () async {
      // Regression: the asset groups these rows under "3-60" but publishes
      // them from day 91, so matching the grouping key rejected valid ages.
      final rows = await dataSource.getLms(
        indicator: 'armCircumferenceForAge',
        sex: 'female',
        position: 180,
      );

      expect(rows, hasLength(1));
      expect(rows.single.position, 180);
    });

    test('linearly interpolates L, M and S between bracketing rows', () async {
      final lower = (await dataSource.getLms(
        indicator: 'weightForLength',
        sex: 'male',
        position: 67.2,
      )).single;
      final upper = (await dataSource.getLms(
        indicator: 'weightForLength',
        sex: 'male',
        position: 67.3,
      )).single;
      final interpolated = (await dataSource.getLms(
        indicator: 'weightForLength',
        sex: 'male',
        position: 67.25,
      )).single;

      expect(interpolated.position, 67.25);
      expect(interpolated.l, closeTo((lower.l + upper.l) / 2, 1e-12));
      expect(interpolated.m, closeTo((lower.m + upper.m) / 2, 1e-12));
      expect(interpolated.s, closeTo((lower.s + upper.s) / 2, 1e-12));
    });

    test(
      'reflects the recumbent-to-standing transition between days 730 and 731',
      () async {
        final recumbent = (await dataSource.getLms(
          indicator: 'lengthHeightForAge',
          sex: 'male',
          position: 730,
        )).single;
        final standing = (await dataSource.getLms(
          indicator: 'lengthHeightForAge',
          sex: 'male',
          position: 731,
        )).single;

        expect(recumbent.m - standing.m, closeTo(0.6715, 0.01));
      },
    );

    test('parses each table only once', () async {
      await dataSource.getLms(
        indicator: 'weightForAge',
        sex: 'female',
        position: 90,
      );
      await dataSource.getLms(
        indicator: 'weightForAge',
        sex: 'female',
        position: 120,
      );

      final rows = await dataSource.getLms(
        indicator: 'weightForAge',
        sex: 'female',
        position: 150,
      );

      expect(rows, hasLength(1));
    });
  });

  group('failures', () {
    late WhoStandardJsonDataSource dataSource;

    setUp(() {
      dataSource = _sourceWith({_assetPath: _realAsset()});
    });

    test('throws when the asset is missing', () {
      final missing = _sourceWith({});

      expect(
        () => missing.getLms(
          indicator: 'weightForAge',
          sex: 'female',
          position: 12,
        ),
        throwsA(isA<WhoStandardsUnavailableException>()),
      );
    });

    test('throws when the asset is not valid JSON', () {
      final malformed = _sourceWith({_assetPath: 'not json'});

      expect(
        () => malformed.getLms(
          indicator: 'weightForAge',
          sex: 'female',
          position: 12,
        ),
        throwsA(isA<WhoStandardsFormatException>()),
      );
    });

    test('throws when the root is not an object', () {
      final wrongRoot = _sourceWith({_assetPath: '[]'});

      expect(
        () => wrongRoot.getLms(
          indicator: 'weightForAge',
          sex: 'female',
          position: 12,
        ),
        throwsA(isA<WhoStandardsFormatException>()),
      );
    });

    test('throws when a row is missing its LMS values', () {
      final broken = _sourceWith({
        _assetPath: '{"weightForAge":{"female":{"0-60":[{"day":0,"m":3.2}]}}}',
      });

      expect(
        () => broken.getLms(
          indicator: 'weightForAge',
          sex: 'female',
          position: 0,
        ),
        throwsA(isA<WhoStandardsFormatException>()),
      );
    });

    test('throws for an unknown indicator', () {
      expect(
        () => dataSource.getLms(
          indicator: 'notAnIndicator',
          sex: 'female',
          position: 365,
        ),
        throwsA(isA<WhoStandardNotAvailableException>()),
      );
    });

    test('throws for a sex with no published standard', () {
      expect(
        () => dataSource.getLms(
          indicator: 'weightForAge',
          sex: 'other',
          position: 365,
        ),
        throwsA(isA<WhoStandardNotAvailableException>()),
      );
    });

    test('throws for an indicator with no rows at all', () {
      final empty = _sourceWith({
        _assetPath: '{"weightForAge":{"female":{"0-60":[]}}}',
      });

      expect(
        () =>
            empty.getLms(indicator: 'weightForAge', sex: 'female', position: 0),
        throwsA(isA<WhoStandardNotAvailableException>()),
      );
    });

    test('throws for a position outside the published coverage', () {
      expect(
        () => dataSource.getLms(
          indicator: 'weightForAge',
          sex: 'female',
          position: 1857,
        ),
        throwsA(isA<WhoStandardOutOfRangeException>()),
      );
    });

    test('returns a row for every position inside the coverage', () async {
      for (final position in [0.0, 0.5, 365.0, 1855.5, 1856.0]) {
        final rows = await dataSource.getLms(
          indicator: 'weightForAge',
          sex: 'female',
          position: position,
        );

        expect(rows, isNotEmpty, reason: 'empty result at $position');
        expect(rows, hasLength(1));
      }
    });

    test(
      'throws a typed failure outside the coverage, never an empty list',
      () {
        for (final position in [-1.0, 1856.5, 1857.0]) {
          expect(
            () => dataSource.getLms(
              indicator: 'weightForAge',
              sex: 'female',
              position: position,
            ),
            throwsA(isA<WhoStandardOutOfRangeException>()),
            reason: 'position $position should be rejected',
          );
        }
      },
    );

    test('accepts the exact coverage boundaries', () async {
      final first = await dataSource.getLms(
        indicator: 'weightForAge',
        sex: 'female',
        position: 0,
      );
      final last = await dataSource.getLms(
        indicator: 'weightForAge',
        sex: 'female',
        position: 1856,
      );

      expect(first, hasLength(1));
      expect(last, hasLength(1));
    });
  });

  group('WhoStandardRepositoryImpl indicator mapping', () {
    late WhoStandardRepositoryImpl repository;

    setUp(() {
      repository = WhoStandardRepositoryImpl(
        _sourceWith({_assetPath: _realAsset()}),
      );
    });

    test('maps every enum value to a key present in the asset', () async {
      const positions = <GrowthIndicator, double>{
        GrowthIndicator.weightForAge: 365,
        GrowthIndicator.lengthForAge: 365,
        GrowthIndicator.bmiForAge: 365,
        GrowthIndicator.headCircumferenceForAge: 365,
        GrowthIndicator.armCircumferenceForAge: 365,
        GrowthIndicator.tricepsSkinfoldForAge: 365,
        GrowthIndicator.subscapularSkinfoldForAge: 365,
        GrowthIndicator.weightForLength: 50,
        GrowthIndicator.weightForHeight: 90,
      };

      for (final indicator in GrowthIndicator.values) {
        final standards = await repository.getStandards(
          indicator: indicator,
          sex: Sex.female,
          position: positions[indicator]!,
        );

        expect(
          standards,
          isNotEmpty,
          reason: '$indicator resolved to an unknown asset key',
        );
      }
    });

    test('maps sex names to the asset keys', () async {
      final female = await repository.getStandards(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.female,
        position: 365,
      );
      final male = await repository.getStandards(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.male,
        position: 365,
      );

      expect(female.single.m, isNot(male.single.m));
    });

    test('the combined length/height key is reachable from the enum', () async {
      final asset = jsonDecode(_realAsset()) as Map<String, dynamic>;

      expect(
        asset.keys,
        contains('lengthHeightForAge'),
        reason: 'the combined WHO key must stay in the asset',
      );

      final standards = await repository.getStandards(
        indicator: GrowthIndicator.lengthForAge,
        sex: Sex.male,
        position: 365,
      );

      expect(standards, hasLength(1));
    });
  });
}
