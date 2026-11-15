import 'package:material_ui/material_ui.dart';

class UserProfileDrawer extends StatelessWidget {
  const UserProfileDrawer({
    super.key,
    required this.userName,
    required this.email,
    this.imageUrl,
    this.onAvatarPressed,
    this.onAccountSwitcherPressed,
    this.onProfilePressed,
    this.onSubscriptionPressed,
    this.onHistoryPressed,
    this.onPrivacyPressed,
    this.onSettingsPressed,
    this.onHelpPressed,
    this.onLogoutPressed,
  });

  final String userName;
  final String email;
  final String? imageUrl;

  final VoidCallback? onAvatarPressed;
  final VoidCallback? onAccountSwitcherPressed;
  final VoidCallback? onProfilePressed;
  final VoidCallback? onSubscriptionPressed;
  final VoidCallback? onHistoryPressed;
  final VoidCallback? onPrivacyPressed;
  final VoidCallback? onSettingsPressed;
  final VoidCallback? onHelpPressed;
  final VoidCallback? onLogoutPressed;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: MediaQuery.sizeOf(context).width,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          children: [
            // Close button
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8, top: 4),
                child: IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ),
            ),

            // User account header
            _ProfileHeader(
              userName: userName,
              email: email,
              imageUrl: imageUrl,
              onAvatarPressed: onAvatarPressed,
              onAccountSwitcherPressed: onAccountSwitcherPressed,
            ),

            const Divider(height: 1),

            // Account management
            _DrawerItem(
              icon: Icons.account_circle_outlined,
              label: 'Gestionar mi cuenta',
              onPressed: onProfilePressed,
            ),

            const Divider(height: 1),

            // Additional options
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _DrawerItem(
                    icon: Icons.workspace_premium_outlined,
                    label: 'Plan y suscripción',
                    onPressed: onSubscriptionPressed,
                  ),
                  const Divider(height: 1),

                  _DrawerItem(
                    icon: Icons.history,
                    label: 'Historial de consultas',
                    onPressed: onHistoryPressed,
                  ),
                  const Divider(height: 1),

                  _DrawerItem(
                    icon: Icons.delete_outline,
                    label: 'Gestionar datos',
                    onPressed: onPrivacyPressed,
                  ),
                  const Divider(height: 1),

                  _DrawerItem(
                    icon: Icons.settings_outlined,
                    label: 'Configuración',
                    onPressed: onSettingsPressed,
                  ),
                  const Divider(height: 1),

                  _DrawerItem(
                    icon: Icons.science_outlined,
                    label: 'Información de GrowthMD',
                    onPressed: onHelpPressed,
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Logout
            _DrawerItem(
              icon: Icons.logout,
              label: 'Cerrar sesión',
              onPressed: onLogoutPressed,
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.userName,
    required this.email,
    this.imageUrl,
    this.onAvatarPressed,
    this.onAccountSwitcherPressed,
  });

  final String userName;
  final String email;
  final String? imageUrl;
  final VoidCallback? onAvatarPressed;
  final VoidCallback? onAccountSwitcherPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar with floating edit button
          Stack(
            clipBehavior: Clip.none,
            children: [
              InkWell(
                onTap: onAvatarPressed,
                customBorder: const CircleBorder(),
                child: CircleAvatar(
                  radius: 26,
                  backgroundImage: imageUrl != null
                      ? NetworkImage(imageUrl!)
                      : null,
                  child: imageUrl == null
                      ? const Icon(Icons.person_outline, size: 28)
                      : null,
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

          // User information aligned with avatar
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    this.onPressed,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        splashColor: colorScheme.primary.withValues(alpha: 0.10),
        highlightColor: colorScheme.onSurface.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          child: Row(
            children: [
              Icon(icon, size: 22, color: colorScheme.onSurface),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}
