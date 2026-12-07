import 'package:flutter/services.dart';
import 'package:growthmd/data/services/app_build_info.dart';
import 'package:growthmd/ui/core/formatters/build_date_formatter.dart';
import 'package:growthmd/ui/profile/widgets/copyable_info_row.dart';
import 'package:material_ui/material_ui.dart';

/// Read-only sheet presenting GrowthMD's layered offline privacy notice.
class PrivacyPolicySheet extends StatefulWidget {
  const PrivacyPolicySheet({super.key, this.buildDate});

  final DateTime? buildDate;

  static const String contactEmail = 'denilson.anachury@gmail.com';
  static const String publicPolicyUrl =
      'https://denniac.github.io/growthmd/privacy/';

  @override
  State<PrivacyPolicySheet> createState() => _PrivacyPolicySheetState();
}

class _PrivacyPolicySheetState extends State<PrivacyPolicySheet> {
  static const Color _ink = Color(0xFF101820);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE1E7EC);

  String? _copiedValue;

  Future<void> _copyValue(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    setState(() => _copiedValue = value);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Política de privacidad',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        privacyUpdatedLabel(
                          buildDate: widget.buildDate ?? AppBuildInfo.buildDate,
                          appVersion: AppBuildInfo.appVersion,
                        ),
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('privacy_sheet_close_icon'),
                  tooltip: 'Cerrar',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: _ink),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _PolicySection(
                        title: 'Almacenamiento local sin servidores',
                        body:
                            'Los registros de pacientes y tu perfil '
                            'profesional se guardan exclusivamente en el '
                            'almacenamiento privado de este dispositivo. '
                            'GrowthMD funciona sin conexión y no transmite '
                            'datos a servidores externos.',
                      ),
                      const SizedBox(height: 12),
                      const _PolicySection(
                        title: 'Qué no recopila',
                        body:
                            'No solicita documentos oficiales de identidad '
                            'como NUIP o registro civil, y no incluye cuentas, '
                            'telemetría, analíticas ni publicidad.',
                      ),
                      const SizedBox(height: 12),
                      const _PolicySection(
                        title: 'Compartición voluntaria',
                        body:
                            'Los reportes PDF y códigos QR se generan sin '
                            'conexión. En el enlace QR, el resumen viaja en el '
                            'fragmento #z1. y se decodifica localmente en el '
                            'navegador sin enviarse a servidores; sin embargo, '
                            'no está cifrado y cualquiera con acceso al código '
                            'puede leerlo. Compártelo solo con acudientes '
                            'autorizados.',
                      ),
                      const SizedBox(height: 12),
                      const _PolicySection(
                        title: 'Permisos del dispositivo',
                        body:
                            'La cámara y la galería se solicitan de forma '
                            'opcional solo cuando decides añadir o cambiar tu '
                            'foto de perfil local.',
                      ),
                      const SizedBox(height: 12),
                      const _PolicySection(
                        title: 'Retención y eliminación',
                        body:
                            'Los datos permanecen en este dispositivo hasta '
                            'que los elimines. Puedes borrar la foto de perfil '
                            'dentro de la app, o eliminar toda la información '
                            'borrando los datos de la aplicación en los '
                            'ajustes del sistema o desinstalándola.',
                      ),
                      const SizedBox(height: 12),
                      const _PolicySection(
                        title: 'Responsabilidad profesional y aviso clínico',
                        body:
                            'Dirigida exclusivamente a profesionales de la '
                            'salud adultos. Conforme a la Ley 1581 de 2012, el '
                            'profesional o institución actúa como Responsable '
                            'del Tratamiento, debe contar con autorización de '
                            'los acudientes y custodiar el dispositivo. Basada '
                            'en la OMS 2006 y la Resolución 2465; no sustituye '
                            'la historia clínica ni el criterio médico.',
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Desarrollador y política completa',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Desarrollador: Denilson Anachury',
                        style: TextStyle(fontSize: 12.5, color: _muted),
                      ),
                      const SizedBox(height: 8),
                      CopyableInfoRow(
                        key: const Key('privacy_copy_email'),
                        icon: Icons.mail_outline,
                        value: PrivacyPolicySheet.contactEmail,
                        isCopied:
                            _copiedValue == PrivacyPolicySheet.contactEmail,
                        onTap: () =>
                            _copyValue(PrivacyPolicySheet.contactEmail),
                      ),
                      const SizedBox(height: 8),
                      CopyableInfoRow(
                        key: const Key('privacy_copy_url'),
                        icon: Icons.link,
                        value: PrivacyPolicySheet.publicPolicyUrl,
                        isCopied:
                            _copiedValue == PrivacyPolicySheet.publicPolicyUrl,
                        onTap: () =>
                            _copyValue(PrivacyPolicySheet.publicPolicyUrl),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cerrar',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _PrivacyPolicySheetState._ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: const TextStyle(
            fontSize: 12.5,
            color: _PrivacyPolicySheetState._muted,
          ),
        ),
      ],
    );
  }
}
