import 'package:material_ui/material_ui.dart';

/// Action chosen in [ProfilePhotoActionSheet].
enum ProfilePhotoAction { camera, gallery, remove }

/// Modal bottom sheet offering camera, gallery, and photo removal options.
class ProfilePhotoActionSheet extends StatelessWidget {
  const ProfilePhotoActionSheet({super.key, required this.hasPhoto});

  final bool hasPhoto;

  static const Color _ink = Color(0xFF101820);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE1E7EC);
  static const Color _tealAccent = Color(0xFF206B7B);

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Foto de perfil',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Elige cómo actualizar tu foto en este dispositivo.',
              style: TextStyle(fontSize: 13, color: _muted),
            ),
            const SizedBox(height: 16),
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: _border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.photo_camera_outlined,
                      color: _tealAccent,
                    ),
                    title: const Text(
                      'Tomar foto',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                    onTap: () =>
                        Navigator.of(context).pop(ProfilePhotoAction.camera),
                  ),
                  const Divider(height: 1, color: _border),
                  ListTile(
                    leading: const Icon(
                      Icons.photo_library_outlined,
                      color: _tealAccent,
                    ),
                    title: const Text(
                      'Elegir de la galería',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                    onTap: () =>
                        Navigator.of(context).pop(ProfilePhotoAction.gallery),
                  ),
                  if (hasPhoto) ...[
                    const Divider(height: 1, color: _border),
                    ListTile(
                      leading: Icon(Icons.delete_outline, color: errorColor),
                      title: Text(
                        'Eliminar foto',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: errorColor,
                        ),
                      ),
                      onTap: () =>
                          Navigator.of(context).pop(ProfilePhotoAction.remove),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}
