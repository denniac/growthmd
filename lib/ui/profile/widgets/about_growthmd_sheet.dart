import 'package:material_ui/material_ui.dart';

/// Read-only sheet describing GrowthMD offline operation and WHO attribution.
class AboutGrowthMdSheet extends StatelessWidget {
  const AboutGrowthMdSheet({super.key});

  static const Color _ink = Color(0xFF101820);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE1E7EC);
  static const Color _tealAccent = Color(0xFF206B7B);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Información de GrowthMD',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Percentiles OMS (0–5 años) · Modo offline · v0.1.0',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _tealAccent,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _border),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cobertura clínica local',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Incluye los 9 indicadores pediátricos OMS (0–60 meses) '
                      'con tablas diarias expandidas, ajuste postural ±0.7 cm, '
                      'curvas P3–P97, historial en el dispositivo y exportación '
                      'PDF/QR sin conexión.',
                      style: TextStyle(fontSize: 13, color: _muted),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Atribución OMS',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Datos derivados de los Patrones de Crecimiento Infantil '
                      'de la Organización Mundial de la Salud (Ginebra, 2006). '
                      'GrowthMD es un proyecto independiente y no está afiliado '
                      'ni certificado por la OMS.',
                      style: TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
}
