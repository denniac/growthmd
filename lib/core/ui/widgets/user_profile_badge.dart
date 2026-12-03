import 'dart:io';

import 'package:material_ui/material_ui.dart';

class UserProfileBadge extends StatelessWidget {
  const UserProfileBadge({
    super.key,
    required this.onBadgePressed,
    this.photoPath,
    this.initials,
    this.avatarImage,
  });

  final VoidCallback onBadgePressed;
  final String? photoPath;
  final String? initials;
  final ImageProvider? avatarImage;

  ImageProvider? _resolvedImage() {
    if (avatarImage != null) return avatarImage;
    final path = photoPath;
    if (path == null || path.isEmpty) return null;
    final file = File(path);
    return file.existsSync() ? FileImage(file) : null;
  }

  @override
  Widget build(BuildContext context) {
    final image = _resolvedImage();
    final trimmedInitials = initials?.trim();

    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onBadgePressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.transparent,
              backgroundImage: image,
              child: image != null
                  ? null
                  : (trimmedInitials != null && trimmedInitials.isNotEmpty)
                  ? Text(
                      trimmedInitials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : const Icon(
                      Icons.person_outline,
                      size: 20,
                      color: Colors.white,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
