// ToDo: add logic to select the Custom or Native theme.
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';
import 'package:growthmd/core/ui/widgets/navigation_bar.dart';

Widget getMainView() {
  if (kIsWeb) {
    return MaterialApp(home: NavigationView(), theme: material3Theme);
  }
  if (Platform.isIOS || Platform.isMacOS) {
    // ToDo: return IOS app
    return MaterialApp(home: NavigationView(), theme: material3Theme);
  }
  return MaterialApp(home: NavigationView(), theme: material3Theme);
}
