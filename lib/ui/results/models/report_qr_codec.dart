import 'dart:convert';
import 'dart:io';

import 'package:growthmd/features/measurement/application/result_report.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';

/// Compact, zero-backend URL codec for read-only QR sharing of a [ResultReport].
///
/// The entire report payload is deflated (raw DEFLATE) and base64url-encoded
/// inside the URL fragment (`#z1.<payload>`) so standard phone cameras open the
/// static web viewer directly without sending patient data over the network.
abstract final class ReportQrCodec {
  static const String defaultBaseUrl = String.fromEnvironment(
    'GROWTHMD_REPORT_BASE_URL',
    defaultValue: 'https://denniac.github.io/growthmd/',
  );

  static const String compressedPrefix = 'z1.';
  static const String uncompressedPrefix = 'v1.';

  static final ZLibCodec _rawDeflate = ZLibCodec(raw: true);

  /// Encodes a formatted report snapshot into a self-contained viewer URL.
  static String encode({
    required String patientName,
    required String? nuip,
    required String sexLabel,
    required String birthDateLabel,
    required String measurementDateLabel,
    required String ageLabel,
    required int ageDays,
    required LengthMeasurementPosition? posturePosition,
    required int? postureAdjustmentCode,
    required List<ResultReportMeasurement> recordedMeasurements,
    required List<ResultReportIndicator> indicators,
    required String? professionalName,
    required String? professionalSubtitle,
    String baseUrl = defaultBaseUrl,
  }) {
    final normalizedNuip = _normalizeOptional(nuip);
    final normalizedProfName = _normalizeOptional(professionalName);
    final normalizedProfSubtitle = _normalizeOptional(professionalSubtitle);

    final payload = <String, Object?>{
      'p': patientName,
      'id': ?normalizedNuip,
      's': _encodeSex(sexLabel),
      'b': birthDateLabel,
      'd': measurementDateLabel,
      'a': ageLabel,
      'ad': ageDays,
      if (posturePosition != null) 'po': _encodePosture(posturePosition),
      'pa': ?postureAdjustmentCode,
      if (recordedMeasurements.isNotEmpty)
        'm': [
          for (final m in recordedMeasurements) [m.label, m.valueLabel],
        ],
      'i': [
        for (final item in indicators)
          [
            _indicatorCode(item.indicator),
            item.valueLabel,
            item.percentileLabel,
            item.zScoreLabel,
            _statusCode(item.status),
          ],
      ],
      'pr': ?normalizedProfName,
      'ps': ?normalizedProfSubtitle,
    };

    final jsonBytes = utf8.encode(jsonEncode(payload));
    final compressed = _rawDeflate.encode(jsonBytes);
    final encoded = base64UrlEncode(compressed).replaceAll('=', '');

    return '${_normalizeBaseUrl(baseUrl)}#$compressedPrefix$encoded';
  }

  /// Decodes a report URL (or raw fragment) produced by [encode].
  ///
  /// Supports both compressed (`z1.`) and uncompressed (`v1.`) payloads and
  /// throws [FormatException] when the input is malformed.
  static DecodedReportQr decode(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Empty QR payload.');
    }

    final Uri parsed;
    try {
      parsed = Uri.parse(trimmed);
    } on FormatException catch (error) {
      throw FormatException('Invalid QR URL: ${error.message}');
    }

    final fragment = parsed.fragment.isNotEmpty
        ? parsed.fragment
        : (trimmed.startsWith(compressedPrefix) ||
                  trimmed.startsWith(uncompressedPrefix)
              ? trimmed
              : '');

    if (fragment.isEmpty) {
      throw const FormatException('Missing QR report fragment.');
    }

    final List<int> utf8Bytes;
    if (fragment.startsWith(compressedPrefix)) {
      final token = fragment.substring(compressedPrefix.length);
      final compressed = _decodeBase64Url(token);
      try {
        utf8Bytes = _rawDeflate.decode(compressed);
      } on Object catch (error) {
        throw FormatException('Invalid compressed QR payload: $error');
      }
    } else if (fragment.startsWith(uncompressedPrefix)) {
      final token = fragment.substring(uncompressedPrefix.length);
      utf8Bytes = _decodeBase64Url(token);
    } else {
      throw const FormatException('Unsupported QR payload version prefix.');
    }

    final Object? decodedJson;
    try {
      decodedJson = jsonDecode(utf8.decode(utf8Bytes));
    } on Object catch (error) {
      throw FormatException('Malformed QR JSON payload: $error');
    }

    if (decodedJson is! Map<String, Object?>) {
      throw const FormatException('QR JSON payload must be an object.');
    }

    return DecodedReportQr.fromJson(decodedJson);
  }

  static List<int> _decodeBase64Url(String token) {
    if (token.isEmpty) {
      throw const FormatException('Empty encoded QR token.');
    }
    try {
      return base64Url.decode(base64Url.normalize(token));
    } on FormatException catch (error) {
      throw FormatException('Invalid base64url QR token: ${error.message}');
    }
  }

  static String _normalizeBaseUrl(String baseUrl) {
    final hashIndex = baseUrl.indexOf('#');
    final withoutFragment = hashIndex >= 0
        ? baseUrl.substring(0, hashIndex)
        : baseUrl;
    final trimmed = withoutFragment.trim();
    if (trimmed.isEmpty) return defaultBaseUrl;
    return trimmed.endsWith('/') ? trimmed : '$trimmed/';
  }

  static String? _normalizeOptional(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static String _encodeSex(String sexLabel) => switch (sexLabel) {
    'Femenino' => 'F',
    'Masculino' => 'M',
    _ => sexLabel,
  };

  static String _encodePosture(LengthMeasurementPosition position) =>
      switch (position) {
        LengthMeasurementPosition.recumbent => 'R',
        LengthMeasurementPosition.standing => 'S',
      };

  static String _indicatorCode(GrowthIndicator indicator) =>
      switch (indicator) {
        GrowthIndicator.weightForAge => 'wfa',
        GrowthIndicator.lengthForAge => 'lfa',
        GrowthIndicator.weightForLength => 'wfl',
        GrowthIndicator.weightForHeight => 'wfh',
        GrowthIndicator.bmiForAge => 'bmi',
        GrowthIndicator.headCircumferenceForAge => 'hcfa',
        GrowthIndicator.armCircumferenceForAge => 'acfa',
        GrowthIndicator.tricepsSkinfoldForAge => 'tsfa',
        GrowthIndicator.subscapularSkinfoldForAge => 'ssfa',
      };

  static int _statusCode(GrowthStatus status) => switch (status) {
    GrowthStatus.normal => 0,
    GrowthStatus.watch => 1,
    GrowthStatus.alert => 2,
  };
}

/// Decoded contents of a GrowthMD QR report URL.
final class DecodedReportQr {
  const DecodedReportQr({
    required this.patientName,
    required this.nuip,
    required this.sexCode,
    required this.birthDateLabel,
    required this.measurementDateLabel,
    required this.ageLabel,
    required this.ageDays,
    required this.postureCode,
    required this.postureAdjustmentCode,
    required this.recordedMeasurements,
    required this.indicators,
    required this.professionalName,
    required this.professionalSubtitle,
  });

  factory DecodedReportQr.fromJson(Map<String, Object?> json) {
    final patientName = json['p'];
    final sexCode = json['s'];
    final birthDateLabel = json['b'];
    final measurementDateLabel = json['d'];
    final ageLabel = json['a'];
    final ageDays = json['ad'];
    final rawIndicators = json['i'];

    if (patientName is! String ||
        sexCode is! String ||
        birthDateLabel is! String ||
        measurementDateLabel is! String ||
        ageLabel is! String ||
        ageDays is! int ||
        rawIndicators is! List) {
      throw const FormatException('Missing required QR report fields.');
    }

    final rawMeasurements = json['m'];
    final measurements = <ResultReportMeasurement>[];
    if (rawMeasurements is List) {
      for (final entry in rawMeasurements) {
        if (entry is! List ||
            entry.length < 2 ||
            entry[0] is! String ||
            entry[1] is! String) {
          throw const FormatException('Invalid recorded measurement entry.');
        }
        measurements.add(
          ResultReportMeasurement(
            label: entry[0] as String,
            valueLabel: entry[1] as String,
          ),
        );
      }
    }

    final indicators = <DecodedReportQrIndicator>[];
    for (final entry in rawIndicators) {
      if (entry is! List ||
          entry.length < 5 ||
          entry[0] is! String ||
          entry[1] is! String ||
          entry[2] is! String ||
          entry[3] is! String ||
          entry[4] is! int) {
        throw const FormatException('Invalid indicator entry in QR payload.');
      }
      indicators.add(
        DecodedReportQrIndicator(
          indicatorCode: entry[0] as String,
          valueLabel: entry[1] as String,
          percentileLabel: entry[2] as String,
          zScoreLabel: entry[3] as String,
          statusCode: entry[4] as int,
        ),
      );
    }

    return DecodedReportQr(
      patientName: patientName,
      nuip: json['id'] as String?,
      sexCode: sexCode,
      birthDateLabel: birthDateLabel,
      measurementDateLabel: measurementDateLabel,
      ageLabel: ageLabel,
      ageDays: ageDays,
      postureCode: json['po'] as String?,
      postureAdjustmentCode: json['pa'] as int?,
      recordedMeasurements: List.unmodifiable(measurements),
      indicators: List.unmodifiable(indicators),
      professionalName: json['pr'] as String?,
      professionalSubtitle: json['ps'] as String?,
    );
  }

  final String patientName;
  final String? nuip;
  final String sexCode;
  final String birthDateLabel;
  final String measurementDateLabel;
  final String ageLabel;
  final int ageDays;
  final String? postureCode;
  final int? postureAdjustmentCode;
  final List<ResultReportMeasurement> recordedMeasurements;
  final List<DecodedReportQrIndicator> indicators;
  final String? professionalName;
  final String? professionalSubtitle;
}

/// Decoded indicator tuple inside a [DecodedReportQr].
final class DecodedReportQrIndicator {
  const DecodedReportQrIndicator({
    required this.indicatorCode,
    required this.valueLabel,
    required this.percentileLabel,
    required this.zScoreLabel,
    required this.statusCode,
  });

  final String indicatorCode;
  final String valueLabel;
  final String percentileLabel;
  final String zScoreLabel;
  final int statusCode;
}
