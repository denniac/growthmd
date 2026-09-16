import 'package:flutter/material.dart';
import 'package:growthmd/core/di/injection.dart';
import 'package:growthmd/core/ui/theme/theme_factory.dart';

void main() {
  configureDependencies();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return getMainView();
  }
}
