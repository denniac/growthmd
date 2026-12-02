import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/adapter/share/device_result_share_channel.dart';
import 'package:growthmd/features/measurement/application/result_share_service.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  group('DeviceResultShareChannel', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('growthmd_share_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('writes PDF file and returns ResultShareShared on success', () async {
      ShareParams? captured;
      final channel = DeviceResultShareChannel(
        directoryProvider: () async => tempDir,
        shareInvoker: (params) async {
          captured = params;
          return const ShareResult('whatsapp', ShareResultStatus.success);
        },
      );

      final outcome = await channel.sharePdf(
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        fileName: 'report.pdf',
        subject: 'Reporte',
        text: 'Resumen',
      );

      expect(outcome, isA<ResultShareShared>());
      expect(captured, isNotNull);
      expect(captured!.files?.single.name, 'report.pdf');
      expect(captured!.files?.single.mimeType, 'application/pdf');
      final written = File('${tempDir.path}/report.pdf');
      expect(await written.readAsBytes(), [1, 2, 3, 4]);
    });

    test('maps ShareResultStatus.dismissed to ResultShareDismissed', () async {
      final channel = DeviceResultShareChannel(
        directoryProvider: () async => tempDir,
        shareInvoker: (_) async =>
            const ShareResult('', ShareResultStatus.dismissed),
      );

      final outcome = await channel.sharePdf(
        bytes: Uint8List.fromList([1, 2]),
        fileName: 'report.pdf',
        subject: 'Reporte',
        text: 'Resumen',
      );

      expect(outcome, isA<ResultShareDismissed>());
    });

    test(
      'falls back to ResultShareSavedLocally on UnimplementedError',
      () async {
        final channel = DeviceResultShareChannel(
          directoryProvider: () async => tempDir,
          shareInvoker: (_) async => throw UnimplementedError('Linux'),
        );

        final outcome = await channel.sharePdf(
          bytes: Uint8List.fromList([9, 8, 7]),
          fileName: 'desktop.pdf',
          subject: 'Reporte',
          text: 'Resumen',
        );

        expect(outcome, isA<ResultShareSavedLocally>());
        final saved = outcome as ResultShareSavedLocally;
        expect(saved.filePath, '${tempDir.path}/desktop.pdf');
        expect(await File(saved.filePath).readAsBytes(), [9, 8, 7]);
      },
    );

    test('returns ResultShareFailure on unexpected errors', () async {
      final channel = DeviceResultShareChannel(
        directoryProvider: () async =>
            throw const FileSystemException('disk full'),
      );

      final outcome = await channel.sharePdf(
        bytes: Uint8List.fromList([1]),
        fileName: 'fail.pdf',
        subject: 'Reporte',
        text: 'Resumen',
      );

      expect(outcome, isA<ResultShareFailure>());
    });
  });
}
