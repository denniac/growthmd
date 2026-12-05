import 'package:material_ui/material_ui.dart';

/// The action that closes a round and returns to the measurement form.
///
/// It is presentation only: it reports the tap and owns no navigation, so the
/// results page decides what a new measurement means. It is drawn as an outline
/// rather than filled, because it is the way back to the form and not the
/// screen's primary action.
class NewMeasurementButton extends StatelessWidget {
  const NewMeasurementButton({super.key, required this.onPressed});

  /// Called on tap; the results page clears the round and changes the tab.
  final VoidCallback onPressed;

  static const double height = 58;
  static const double cornerRadius = 14;
  static const double borderWidth = 1;

  static const Color backgroundColor = Color(0xFFF3F7FA);
  static const Color accentColor = Color(0xFF087E9B);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Material(
        color: backgroundColor,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cornerRadius),
          side: const BorderSide(color: accentColor, width: borderWidth),
        ),
        child: InkWell(
          onTap: onPressed,
          child: const Center(
            child: Text(
              '← Nueva medición',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: accentColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
