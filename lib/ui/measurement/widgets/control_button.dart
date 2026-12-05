import 'package:material_ui/material_ui.dart';

class ControlButton extends StatelessWidget {
  const ControlButton({super.key, required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: const Color(0xFF206B7B),
          disabledForegroundColor: const Color(0xFFD0D9E1),
          side: const BorderSide(color: Color(0xFFDDE5EC)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Icon(icon, size: 19),
      ),
    );
  }
}
