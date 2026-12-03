import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/di/injection.dart';
import 'package:growthmd/core/ui/theme/theme_factory.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/growth_chart_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/result_share_viewmodel.dart';
import 'package:growthmd/features/patient/presentation/viewmodel/patient_viewmodel.dart';
import 'package:growthmd/features/profile/presentation/viewmodel/profile_viewmodel.dart';
import 'package:provider/provider.dart';

void main() {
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
      child: getMainView(),
    );
  }
}
