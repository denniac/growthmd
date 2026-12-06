import 'package:material_ui/material_ui.dart';

/// Tappable bordered row that displays a contact or URL value and indicates
/// when it has been copied to the clipboard.
class CopyableInfoRow extends StatelessWidget {
  const CopyableInfoRow({
    super.key,
    required this.icon,
    required this.value,
    required this.isCopied,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final bool isCopied;
  final VoidCallback onTap;

  static const Color _ink = Color(0xFF101820);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE1E7EC);
  static const Color _fill = Color(0xFFFAFBFC);

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Material(
      color: _fill,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: _border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Icon(icon, size: 15, color: primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (isCopied) ...[
                Icon(Icons.check, size: 14, color: primary),
                const SizedBox(width: 4),
                Text(
                  'Copiado',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
              ] else
                const Icon(Icons.copy_outlined, size: 15, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}
