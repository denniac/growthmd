import 'dart:typed_data';

import 'package:growthmd/features/measurement/application/result_report.dart';

/// Builds a read-only PDF binary from a formatted [ResultReport].
abstract interface class ResultPdfGenerator {
  Future<Uint8List> generate(ResultReport report);
}

/// Dispatches a generated PDF report through the device share mechanism.
abstract interface class ResultShareChannel {
  Future<ResultShareOutcome> sharePdf({
    required Uint8List bytes,
    required String fileName,
    required String subject,
    required String text,
  });
}

/// Outcome of attempting to share a generated result PDF.
sealed class ResultShareOutcome {
  const ResultShareOutcome();
}

/// The platform share sheet reported that a share target was selected.
final class ResultShareShared extends ResultShareOutcome {
  const ResultShareShared();
}

/// The user closed the platform share sheet without picking a target.
final class ResultShareDismissed extends ResultShareOutcome {
  const ResultShareDismissed();
}

/// Native file sharing was unavailable (for example on Linux desktop), so the
/// generated PDF was kept locally at [filePath].
final class ResultShareSavedLocally extends ResultShareOutcome {
  const ResultShareSavedLocally(this.filePath);

  final String filePath;
}

/// Sharing or saving the generated PDF failed.
final class ResultShareFailure extends ResultShareOutcome {
  const ResultShareFailure(this.message);

  final String message;
}
