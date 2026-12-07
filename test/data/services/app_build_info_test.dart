import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/data/services/app_build_info.dart';
import 'package:growthmd/ui/core/formatters/build_date_formatter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(AppBuildInfo.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    AppBuildInfo.resetForTesting();
  });

  group('AppBuildInfo.parseIsoDate', () {
    test('parses valid ISO date in UTC and trims whitespace', () {
      expect(
        AppBuildInfo.parseIsoDate('2026-12-07'),
        DateTime.utc(2026, 12, 7),
      );
      expect(
        AppBuildInfo.parseIsoDate('  2026-01-05  '),
        DateTime.utc(2026, 1, 5),
      );
    });

    test(
      'returns null for empty, malformed, or nonexistent calendar dates',
      () {
        expect(AppBuildInfo.parseIsoDate(null), isNull);
        expect(AppBuildInfo.parseIsoDate(''), isNull);
        expect(AppBuildInfo.parseIsoDate('07-12-2026'), isNull);
        expect(AppBuildInfo.parseIsoDate('2026-13-01'), isNull);
        expect(AppBuildInfo.parseIsoDate('2026-02-30'), isNull);
      },
    );
  });

  group('AppBuildInfo.initialize', () {
    test(
      'reads build date from platform channel when defined date is absent',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'getBuildDate') return '2026-12-07';
              return null;
            });

        await AppBuildInfo.initialize();

        expect(AppBuildInfo.buildDate, DateTime.utc(2026, 12, 7));
      },
    );

    test('falls back to null when platform channel is missing', () async {
      await AppBuildInfo.initialize();

      expect(AppBuildInfo.buildDate, isNull);
    });

    test('prefers defined build date over platform channel', () async {
      var channelCalled = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            channelCalled = true;
            return '2026-12-07';
          });

      await AppBuildInfo.initialize(definedDateOverride: '2026-12-09');

      expect(channelCalled, isFalse);
      expect(AppBuildInfo.buildDate, DateTime.utc(2026, 12, 9));
    });
  });

  group('build_date_formatter', () {
    test('formats Spanish long date and privacy updated subtitle', () {
      final date = DateTime.utc(2026, 12, 7);
      expect(formatSpanishLongDate(date), '7 de diciembre de 2026');
      expect(
        privacyUpdatedLabel(buildDate: date, appVersion: '0.1.0'),
        'Actualizada el 7 de diciembre de 2026',
      );
    });

    test('falls back to app version when build date is null', () {
      expect(
        privacyUpdatedLabel(buildDate: null, appVersion: '0.1.0'),
        'Actualizada en la versión 0.1.0',
      );
    });
  });
}
