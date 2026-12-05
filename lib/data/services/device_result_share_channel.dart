import 'dart:io';
import 'dart:typed_data';

import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/measurement/application/result_share_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

typedef ShareParamsInvoker = Future<ShareResult> Function(ShareParams params);

/// Writes the generated PDF to a temporary file and opens the platform share
/// sheet, falling back to reporting the saved file path where file sharing is
/// unsupported (such as Linux desktop).
class DeviceResultShareChannel implements ResultShareChannel {
  DeviceResultShareChannel({
    Future<Directory> Function()? directoryProvider,
    ShareParamsInvoker? shareInvoker,
  }) : _directoryProvider = directoryProvider ?? getTemporaryDirectory,
       _shareInvoker = shareInvoker ?? SharePlus.instance.share;

  final Future<Directory> Function() _directoryProvider;
  final ShareParamsInvoker _shareInvoker;

  @override
  Future<ResultShareOutcome> sharePdf({
    required Uint8List bytes,
    required String fileName,
    required String subject,
    required String text,
  }) async {
    File? outputFile;

    try {
      final directory = await _directoryProvider();
      outputFile = File('${directory.path}${Platform.pathSeparator}$fileName');
      await outputFile.writeAsBytes(bytes, flush: true);

      final result = await _shareInvoker(
        ShareParams(
          files: [
            XFile(outputFile.path, mimeType: 'application/pdf', name: fileName),
          ],
          subject: subject,
          text: text,
        ),
      );

      return switch (result.status) {
        ShareResultStatus.success => const ResultShareShared(),
        ShareResultStatus.dismissed => const ResultShareDismissed(),
        ShareResultStatus.unavailable => ResultShareSavedLocally(
          outputFile.path,
        ),
      };
    } on UnimplementedError {
      if (outputFile != null) {
        return ResultShareSavedLocally(outputFile.path);
      }
      return const ResultShareFailure(
        'No se pudo guardar ni compartir el archivo PDF.',
      );
    } on UnsupportedError {
      if (outputFile != null) {
        return ResultShareSavedLocally(outputFile.path);
      }
      return const ResultShareFailure(
        'No se pudo guardar ni compartir el archivo PDF.',
      );
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to share result PDF: $error',
        error: error,
        stackTrace: stackTrace,
      );
      return const ResultShareFailure('No se pudo compartir el archivo PDF.');
    }
  }
}
