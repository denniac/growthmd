import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';

class PageTitle extends StatelessWidget {
  final String title;

  const PageTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 10.0,
        letterSpacing: 1.7,
        fontWeight: FontWeight.w500,
        color: primaryColorLight,
      ),
    );
  }
}
