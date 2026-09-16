import 'package:flutter/material.dart';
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
        letterSpacing: 1.5,
        fontWeight: FontWeight.w600,
        color: primaryColorLight,
      ),
    );
  }
}
