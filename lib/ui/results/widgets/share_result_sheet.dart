import 'package:growthmd/features/measurement/application/result_report.dart';
import 'package:growthmd/features/measurement/application/result_share_service.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/result_share_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Modal bottom sheet displaying an offline read-only QR summary and a PDF
/// export/share action.
class ShareResultSheet extends StatelessWidget {
  const ShareResultSheet({super.key, required this.report});

  final ResultReport report;

  static const Color _ink = Color(0xFF101820);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE1E7EC);
  static const Color _tealAccent = Color(0xFF206B7B);

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ResultShareViewModel>();
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.primary;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Compartir resultado',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                report.patientName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _tealAccent,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Solo lectura · Sin conexión',
                style: TextStyle(fontSize: 13, color: _muted),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  children: [
                    QrImageView(
                      key: const Key('share_result_qr_code'),
                      data: report.qrPayload,
                      version: QrVersions.auto,
                      errorCorrectionLevel: QrErrorCorrectLevel.M,
                      size: 220,
                      backgroundColor: Colors.white,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Escanea con la cámara de cualquier celular para abrir '
                      'el reporte de solo lectura en el navegador, sin instalar '
                      'apps ni crear cuenta.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
              if (viewModel.errorMessage case final error?) ...[
                const SizedBox(height: 12),
                Text(
                  error,
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.error,
                  ),
                ),
              ] else if (viewModel.lastOutcome case ResultShareSavedLocally(
                :final filePath,
              )) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFBFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Text(
                    'PDF guardado localmente: $filePath',
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: FilledButton(
                  onPressed: viewModel.isGenerating
                      ? null
                      : () => _onSharePdf(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: activeColor,
                    foregroundColor: Colors.white,
                    shadowColor: activeColor.withValues(alpha: 0.35),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.picture_as_pdf_outlined, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Compartir PDF',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onSharePdf(BuildContext context) async {
    final outcome = await context.read<ResultShareViewModel>().sharePdf(report);

    if (!context.mounted) return;

    if (outcome is ResultShareShared) {
      Navigator.of(context).pop();
    }
  }
}
