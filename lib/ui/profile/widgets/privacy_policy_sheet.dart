import 'package:material_ui/material_ui.dart';

/// Read-only sheet presenting GrowthMD's offline privacy notice and data use.
class PrivacyPolicySheet extends StatelessWidget {
  const PrivacyPolicySheet({super.key});

  static const Color _ink = Color(0xFF101820);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE1E7EC);
  static const Color _tealAccent = Color(0xFF206B7B);

  static const String publicPolicyUrl =
      'https://denniac.github.io/growthmd/privacy/';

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
                'Privacidad y uso de datos',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Modo offline · Almacenamiento local en tu dispositivo',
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
                    _PolicySection(
                      title: 'Almacenamiento local y sin servidores',
                      body:
                          'Los registros de pacientes (nombre, fecha de '
                          'nacimiento, sexo, mediciones e historial) y tu '
                          'perfil profesional local (nombre, subtítulo y foto '
                          'opcional) se almacenan exclusivamente en este '
                          'dispositivo. GrowthMD no recopila telemetría, '
                          'analíticas ni identificadores publicitarios, y no '
                          'envía datos de pacientes a servidores externos.',
                    ),
                    SizedBox(height: 12),
                    _PolicySection(
                      title: 'Sin documentos oficiales de identidad',
                      body:
                          'Para proteger la privacidad de los menores, GrowthMD '
                          'no solicita ni almacena NUIP, registro civil ni '
                          'otros números oficiales de identificación.',
                    ),
                    SizedBox(height: 12),
                    _PolicySection(
                      title: 'Exportación PDF y códigos QR',
                      body:
                          'Los reportes PDF y códigos QR se generan sin '
                          'conexión en el dispositivo. En los enlaces QR, el '
                          'resumen clínico viaja únicamente en el fragmento '
                          'URL (#z1.), por lo que ningún servidor recibe la '
                          'información; sin embargo, el enlace no está '
                          'cifrado y cualquier persona con acceso al código '
                          'puede leerlo. Compártelo solo con padres o '
                          'acudientes autorizados.',
                    ),
                    SizedBox(height: 12),
                    _PolicySection(
                      title: 'Permisos del dispositivo',
                      body:
                          'Los permisos de cámara y galería se solicitan '
                          'únicamente si decides agregar o actualizar tu foto '
                          'de perfil profesional local.',
                    ),
                    SizedBox(height: 12),
                    _PolicySection(
                      title: 'Uso profesional y protección de menores',
                      body:
                          'Esta aplicación está dirigida exclusivamente a '
                          'profesionales de la salud adultos. Conforme a la '
                          'Ley 1581 de 2012, el profesional es responsable del '
                          'tratamiento de los datos registrados en su '
                          'dispositivo, debe contar con la autorización previa '
                          'e informada de los padres o representantes legales '
                          'y debe custodiar la seguridad del equipo.',
                    ),
                    SizedBox(height: 12),
                    _PolicySection(
                      title: 'Descargo clínico',
                      body:
                          'GrowthMD es una herramienta de apoyo antropométrico '
                          'basada en los estándares OMS (2006) y la '
                          'Resolución 2465. No sustituye una historia clínica '
                          'oficial ni el criterio médico.',
                    ),
                    SizedBox(height: 12),
                    _PolicySection(
                      title: 'Responsable y contacto',
                      body:
                          'Responsable: Denilson Anachury (persona natural)\n'
                          'Correo: denilson.anachury@gmail.com\n'
                          'Versión web: $publicPolicyUrl',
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
            color: PrivacyPolicySheet._ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: const TextStyle(
            fontSize: 12.5,
            color: PrivacyPolicySheet._muted,
          ),
        ),
      ],
    );
  }
}
