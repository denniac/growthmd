// ToDo: add logic to select the Custom or Native theme.
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';
import 'package:growthmd/core/ui/widgets/navigation_bar.dart';
import 'package:growthmd/core/ui/widgets/unfocus_on_tap_outside.dart';

Widget getMainView() {
  if (kIsWeb) {
    return _buildApp();
  }
  if (Platform.isIOS || Platform.isMacOS) {
    // ToDo: return IOS app
    return _buildApp();
  }
  return _buildApp();
}

MaterialApp _buildApp() {
  return MaterialApp(
    home: const NavigationView(),
    theme: material3Theme,
    builder: (_, child) =>
        UnfocusOnTapOutside(child: child ?? const SizedBox.shrink()),
  );
}
