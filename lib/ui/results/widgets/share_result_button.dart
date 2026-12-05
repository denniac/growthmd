import 'package:material_ui/material_ui.dart';

/// Primary action on `RESULTADOS` to open the read-only QR/PDF share sheet.
class ShareResultButton extends StatelessWidget {
  const ShareResultButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  static const double height = 58;
  static const double cornerRadius = 16;

  @override
  Widget build(BuildContext context) {
    final activeColor = Theme.of(context).colorScheme.primary;

    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: activeColor,
          foregroundColor: Colors.white,
          shadowColor: activeColor.withValues(alpha: 0.35),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cornerRadius),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.share_outlined, size: 18),
            SizedBox(width: 8),
            Text(
              'Compartir resultado',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
