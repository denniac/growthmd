import 'package:material_ui/material_ui.dart';

final primaryColor = const Color.fromRGBO(25, 107, 124, 1);
final primaryColorLight = const Color.fromRGBO(148, 163, 184, 1);

final material3Theme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: primaryColor),
  useMaterial3: true,
  fontFamily: 'DM Sans',
  appBarTheme: AppBarTheme(
    backgroundColor: primaryColor,
    foregroundColor: Colors.white,
    toolbarHeight: 76.0,
  ),
);
