// ToDo: add logic to select the Custom or Native theme.
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:flutter/material.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';
import 'package:growthmd/core/ui/widgets/navigation_bar.dart';

final logger = Logger();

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
