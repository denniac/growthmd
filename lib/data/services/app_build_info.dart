import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Reads build-time metadata (version and compile date) for UI attribution.
///
/// Build date resolution order:
/// 1. Compile-time `--dart-define=GROWTHMD_BUILD_DATE=YYYY-MM-DD`.
/// 2. Native platform channel (`growthmd/build_info` → `getBuildDate`), which
///    on Android returns `BuildConfig.BUILD_DATE` injected by Gradle.
/// 3. `null` when unavailable (callers fall back to [appVersion]).
abstract final class AppBuildInfo {
  static const String channelName = 'growthmd/build_info';
  static const MethodChannel _channel = MethodChannel(channelName);

  static const String appVersion = String.fromEnvironment(
    'GROWTHMD_APP_VERSION',
    defaultValue: '0.1.0',
  );

  static const String definedBuildDate = String.fromEnvironment(
    'GROWTHMD_BUILD_DATE',
  );

  static DateTime? _buildDate = parseIsoDate(definedBuildDate);

  static DateTime? get buildDate => _buildDate;

  /// Resolves [buildDate] once at startup before mounting the widget tree.
  static Future<void> initialize({
    MethodChannel? channel,
    String? definedDateOverride,
  }) async {
    final defined = parseIsoDate(definedDateOverride ?? definedBuildDate);
    if (defined != null) {
      _buildDate = defined;
      return;
    }

    try {
      final raw = await (channel ?? _channel).invokeMethod<String>(
        'getBuildDate',
      );
      _buildDate = parseIsoDate(raw);
    } on MissingPluginException {
      _buildDate = null;
    } on PlatformException {
      _buildDate = null;
    }
  }

  /// Parses an ISO `YYYY-MM-DD` date strictly in UTC, returning `null` for
  /// empty, malformed, or nonexistent calendar dates.
  static DateTime? parseIsoDate(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
    if (match == null) return null;

    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);

    if (month < 1 || month > 12 || day < 1 || day > 31) return null;

    final date = DateTime.utc(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }

  @visibleForTesting
  static void setBuildDateForTesting(DateTime? date) {
    _buildDate = date;
  }

  @visibleForTesting
  static void resetForTesting() {
    _buildDate = parseIsoDate(definedBuildDate);
  }
}
