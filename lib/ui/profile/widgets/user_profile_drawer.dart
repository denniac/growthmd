import 'dart:io';

import 'package:growthmd/data/services/app_build_info.dart';
import 'package:growthmd/domain/models/professional_profile.dart';
import 'package:material_ui/material_ui.dart';

class UserProfileDrawer extends StatelessWidget {
  const UserProfileDrawer({
    super.key,
    required this.profile,
    this.avatarImage,
    this.onAvatarPressed,
    this.onEditProfilePressed,
    this.onAboutPressed,
    this.onPrivacyPressed,
  });

  final ProfessionalProfile profile;
  final ImageProvider? avatarImage;

  final VoidCallback? onAvatarPressed;
  final VoidCallback? onEditProfilePressed;
  final VoidCallback? onAboutPressed;
  final VoidCallback? onPrivacyPressed;

  static const Color _drawerBackground = Color(0xFFEEF2F7);
  static const Color _cardBorder = Color(0xFFE1E7EC);
  static const Color _muted = Color(0xFF64748B);
  static const double _cardRadius = 16;

  @override
  Widget build(BuildContext context) {
    final hasName = profile.fullName.trim().isNotEmpty;
    final hasSubtitle = profile.subtitle.trim().isNotEmpty;
    final displayName = hasName
        ? profile.fullName.trim()
        : 'Profesional sin configurar';
    final displaySubtitle = hasSubtitle
        ? profile.subtitle.trim()
        : (hasName
              ? 'Perfil local configurado'
              : 'Toca para personalizar tu perfil');

    return Drawer(
      width: MediaQuery.sizeOf(context).width,
      backgroundColor: _drawerBackground,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8, top: 4),
                child: IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Color(0xFF101820)),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _ProfileHeader(
                    displayName: displayName,
                    displaySubtitle: displaySubtitle,
                    photoPath: profile.photoPath,
                    initials: profile.initials,
                    avatarImage: avatarImage,
                    onAvatarPressed: onAvatarPressed,
                    onHeaderPressed: onEditProfilePressed,
                  ),
                  const SizedBox(height: 12),
                  _DrawerItem(
                    icon: Icons.edit_outlined,
                    label: 'Editar perfil',
                    onPressed: onEditProfilePressed,
                  ),
                  const SizedBox(height: 12),
                  _DrawerItem(
                    icon: Icons.photo_camera_outlined,
                    label: 'Actualizar foto de perfil',
                    onPressed: onAvatarPressed,
                  ),
                  const SizedBox(height: 12),
                  _DrawerItem(
                    icon: Icons.info_outline,
                    label: 'Acerca de GrowthMD',
                    onPressed: onAboutPressed,
                  ),
                  const SizedBox(height: 12),
                  _DrawerItem(
                    icon: Icons.privacy_tip_outlined,
                    label: 'Política de privacidad',
                    onPressed: onPrivacyPressed,
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Text(
                'GrowthMD · v${AppBuildInfo.appVersion}',
                key: Key('profile_drawer_footer'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: _muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.displayName,
    required this.displaySubtitle,
    this.photoPath,
    this.initials,
    this.avatarImage,
    this.onAvatarPressed,
    this.onHeaderPressed,
  });

  final String displayName;
  final String displaySubtitle;
  final String? photoPath;
  final String? initials;
  final ImageProvider? avatarImage;
  final VoidCallback? onAvatarPressed;
  final VoidCallback? onHeaderPressed;

  static const Color _ink = Color(0xFF101820);
  static const Color _muted = Color(0xFF64748B);

  ImageProvider? _resolvedImage() {
    if (avatarImage != null) return avatarImage;
    final path = photoPath;
    if (path == null || path.isEmpty) return null;
    final file = File(path);
    return file.existsSync() ? FileImage(file) : null;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final image = _resolvedImage();
    final trimmedInitials = initials?.trim();

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UserProfileDrawer._cardRadius),
        side: const BorderSide(color: UserProfileDrawer._cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                InkWell(
                  key: const Key('profile_drawer_avatar_button'),
                  onTap: onAvatarPressed,
                  customBorder: const CircleBorder(),
                  child: CircleAvatar(
                    radius: 26,
                    backgroundColor: colorScheme.primary.withValues(
                      alpha: 0.12,
                    ),
                    backgroundImage: image,
                    child: image != null
                        ? null
                        : (trimmedInitials != null &&
                              trimmedInitials.isNotEmpty)
                        ? Text(
                            trimmedInitials,
                            style: TextStyle(
                              color: colorScheme.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : Icon(
                            Icons.person_outline,
                            size: 28,
                            color: colorScheme.primary,
                          ),
                  ),
                ),
                Positioned(
                  right: -4,
                  bottom: -2,
                  child: Material(
                    color: colorScheme.surfaceContainerHighest,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: InkWell(
                      onTap: onAvatarPressed,
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 23,
                        height: 23,
                        child: Icon(Icons.edit_outlined, size: 13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: InkWell(
                onTap: onHeaderPressed,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        displaySubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({required this.icon, required this.label, this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  static const Color _ink = Color(0xFF101820);
  static const Color _tealAccent = Color(0xFF206B7B);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UserProfileDrawer._cardRadius),
        side: const BorderSide(color: UserProfileDrawer._cardBorder),
      ),
      child: InkWell(
        onTap: onPressed,
        splashColor: colorScheme.primary.withValues(alpha: 0.10),
        highlightColor: colorScheme.onSurface.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              Icon(icon, size: 22, color: _tealAccent),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: _ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
