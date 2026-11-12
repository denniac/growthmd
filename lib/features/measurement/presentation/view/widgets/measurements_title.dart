import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';

class MeasurementsTitle extends StatelessWidget {
  const MeasurementsTitle({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Divider(color: Color.fromRGBO(226, 232, 237, 1), height: 0.1),
        ),

        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 10.0,
              letterSpacing: 1.7,
              fontWeight: FontWeight.w500,
              color: primaryColorLight,
            ),
          ),
        ),

        const Expanded(
          child: Divider(color: Color.fromRGBO(226, 232, 237, 1), height: 0.1),
        ),
      ],
    );
  }
}
