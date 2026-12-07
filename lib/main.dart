import 'package:growthmd/config/dependencies.dart';
import 'package:growthmd/data/services/app_build_info.dart';
import 'package:growthmd/ui/core/themes/app_theme.dart';
import 'package:growthmd/ui/core/widgets/unfocus_on_tap_outside.dart';
import 'package:growthmd/ui/history/view_models/history_viewmodel.dart';
import 'package:growthmd/ui/measurement/view_models/measurement_viewmodel.dart';
import 'package:growthmd/ui/measurement/view_models/patient_viewmodel.dart';
import 'package:growthmd/ui/profile/view_models/profile_viewmodel.dart';
import 'package:growthmd/ui/results/view_models/growth_chart_viewmodel.dart';
import 'package:growthmd/ui/results/view_models/result_share_viewmodel.dart';
import 'package:growthmd/ui/shell/navigation_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppBuildInfo.initialize();
  configureDependencies();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => getIt<PatientViewModel>()),
        ChangeNotifierProvider(create: (_) => getIt<MeasurementViewModel>()),
        ChangeNotifierProvider(create: (_) => getIt<HistoryViewModel>()),
        ChangeNotifierProvider(create: (_) => getIt<GrowthChartViewModel>()),
        ChangeNotifierProvider(create: (_) => getIt<ResultShareViewModel>()),
        ChangeNotifierProvider(
          create: (_) => getIt<ProfileViewModel>()..loadProfile(),
        ),
      ],
      child: MaterialApp(
        home: const NavigationView(),
        theme: material3Theme,
        builder: (_, child) =>
            UnfocusOnTapOutside(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
