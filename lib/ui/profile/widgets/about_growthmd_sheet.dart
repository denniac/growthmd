import 'package:flutter/services.dart';
import 'package:growthmd/ui/profile/widgets/copyable_info_row.dart';
import 'package:material_ui/material_ui.dart';

/// Read-only sheet describing GrowthMD's intended use, clinical references,
/// WHO attribution, developer contact, and open-source licenses.
class AboutGrowthMdSheet extends StatefulWidget {
  const AboutGrowthMdSheet({super.key});

  static const String appVersion = '0.1.0';
  static const String contactEmail = 'denilson.anachury@gmail.com';

  @override
  State<AboutGrowthMdSheet> createState() => _AboutGrowthMdSheetState();
}

class _AboutGrowthMdSheetState extends State<AboutGrowthMdSheet> {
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
    final primary = Theme.of(context).colorScheme.primary;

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
                        'Acerca de GrowthMD',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Percentiles OMS de 0 a 5 años · v${AboutGrowthMdSheet.appVersion}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('about_sheet_close_icon'),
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
                      const _AboutSection(
                        title: 'Uso previsto',
                        body:
                            'Herramienta offline de apoyo antropométrico para '
                            'profesionales de la salud. Calcula los 9 '
                            'indicadores pediátricos de la OMS con tablas '
                            'diarias expandidas, ajuste postural de ±0.7 cm, '
                            'curvas P3–P97, historial local y exportación en '
                            'PDF o código QR.',
                      ),
                      const SizedBox(height: 12),
                      const _AboutSection(
                        title: 'Aviso clínico',
                        body:
                            'No constituye una historia clínica oficial ni '
                            'sustituye el criterio médico profesional ni las '
                            'obligaciones legales de custodia de historia '
                            'clínica.',
                      ),
                      const SizedBox(height: 12),
                      const _AboutSection(
                        title: 'Referencias y atribución OMS',
                        body:
                            'Basada en los Patrones de Crecimiento Infantil de '
                            'la Organización Mundial de la Salud, Ginebra '
                            '2006, y los criterios clínicos de la Resolución '
                            '2465. GrowthMD es un proyecto independiente y no '
                            'está afiliado ni certificado por la OMS.',
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Desarrollador y licencias',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Desarrollado por Denilson Anachury.',
                        style: TextStyle(fontSize: 12.5, color: _muted),
                      ),
                      const SizedBox(height: 8),
                      CopyableInfoRow(
                        key: const Key('about_copy_email'),
                        icon: Icons.mail_outline,
                        value: AboutGrowthMdSheet.contactEmail,
                        isCopied:
                            _copiedValue == AboutGrowthMdSheet.contactEmail,
                        onTap: () =>
                            _copyValue(AboutGrowthMdSheet.contactEmail),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Código fuente bajo licencia MIT; los datos derivados '
                        'de la OMS están excluidos y sujetos a los términos '
                        'de la OMS.',
                        style: TextStyle(fontSize: 12, color: _muted),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('about_open_licenses_button'),
                          onPressed: () => showLicensePage(
                            context: context,
                            applicationName: 'GrowthMD',
                            applicationVersion: AboutGrowthMdSheet.appVersion,
                            applicationLegalese:
                                '© 2026 Denilson Anachury · Licencia MIT. '
                                'Los datos derivados de la OMS están excluidos '
                                'y sujetos a los términos de la OMS.',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _ink,
                            side: const BorderSide(color: _border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          icon: const Icon(
                            Icons.description_outlined,
                            size: 18,
                          ),
                          label: const Text(
                            'Licencias de código abierto',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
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

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.title, required this.body});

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
            color: _AboutGrowthMdSheetState._ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: const TextStyle(
            fontSize: 12.5,
            color: _AboutGrowthMdSheetState._muted,
          ),
        ),
      ],
    );
  }
}
