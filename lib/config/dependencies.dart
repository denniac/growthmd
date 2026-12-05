import 'package:get_it/get_it.dart';
import 'package:growthmd/data/repositories/measurement_local_device_repository.dart';
import 'package:growthmd/data/repositories/patient_local_device_repository.dart';
import 'package:growthmd/data/repositories/profile_local_device_repository.dart';
import 'package:growthmd/data/repositories/who_standard_repository_impl.dart';
import 'package:growthmd/data/services/device_profile_photo_picker.dart';
import 'package:growthmd/data/services/device_result_share_channel.dart';
import 'package:growthmd/data/services/local_store.dart';
import 'package:growthmd/data/services/profile_photo_picker.dart';
import 'package:growthmd/data/services/result_share_service.dart';
import 'package:growthmd/data/services/shared_preferences_local_store.dart';
import 'package:growthmd/data/services/who_result_pdf_generator.dart';
import 'package:growthmd/data/services/who_standard_data_source.dart';
import 'package:growthmd/data/services/who_standard_json_data_source.dart';
import 'package:growthmd/domain/calculators/growth_calculator.dart';
import 'package:growthmd/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/domain/repositories/measurement_repository.dart';
import 'package:growthmd/domain/repositories/patient_repository.dart';
import 'package:growthmd/domain/repositories/profile_repository.dart';
import 'package:growthmd/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/ui/history/view_models/history_viewmodel.dart';
import 'package:growthmd/ui/measurement/view_models/measurement_viewmodel.dart';
import 'package:growthmd/ui/measurement/view_models/patient_viewmodel.dart';
import 'package:growthmd/ui/profile/view_models/profile_viewmodel.dart';
import 'package:growthmd/ui/results/view_models/growth_chart_viewmodel.dart';
import 'package:growthmd/ui/results/view_models/result_share_viewmodel.dart';

final getIt = GetIt.instance;

/// Composition root.
///
/// get_it is the service locator and nothing else: it builds and holds the
/// dependencies. It does not hand them to widgets. View models are constructed
/// here and then provided to the widget tree by the `MultiProvider` in
/// `main.dart`, so no widget ever calls `getIt<T>()`.
void configureDependencies() {
  getIt.registerLazySingleton<LocalStore>(() => SharedPreferencesLocalStore());
  getIt.registerLazySingleton<PatientRepository>(
    () => PatientLocalDeviceRepository(store: getIt<LocalStore>()),
  );
  getIt.registerLazySingleton<MeasurementRepository>(
    () => MeasurementLocalDeviceRepository(store: getIt<LocalStore>()),
  );
  getIt.registerLazySingleton<WhoStandardDataSource>(
    () => WhoStandardJsonDataSource(),
  );
  getIt.registerLazySingleton<WhoStandardRepository>(
    () => WhoStandardRepositoryImpl(getIt<WhoStandardDataSource>()),
  );
  getIt.registerLazySingleton<GrowthCalculator>(
    () => GrowthCalculator(getIt<WhoStandardRepository>()),
  );
  getIt.registerLazySingleton<GrowthCurveCalculator>(
    () => GrowthCurveCalculator(getIt<WhoStandardRepository>()),
  );
  getIt.registerLazySingleton<ResultPdfGenerator>(
    () => WhoResultPdfGenerator(),
  );
  getIt.registerLazySingleton<ResultShareChannel>(
    () => DeviceResultShareChannel(),
  );
  getIt.registerLazySingleton<ProfileRepository>(
    () => ProfileLocalDeviceRepository(store: getIt<LocalStore>()),
  );
  getIt.registerLazySingleton<ProfilePhotoPicker>(
    () => DeviceProfilePhotoPicker(),
  );
  getIt.registerFactory<HistoryViewModel>(
    () => HistoryViewModel(
      getIt<MeasurementRepository>(),
      getIt<PatientRepository>(),
    ),
  );
  getIt.registerFactory<PatientViewModel>(
    () => PatientViewModel(getIt<PatientRepository>()),
  );
  getIt.registerFactory<MeasurementViewModel>(
    () => MeasurementViewModel(
      getIt<GrowthCalculator>(),
      patientRepository: getIt<PatientRepository>(),
      measurementRepository: getIt<MeasurementRepository>(),
    ),
  );
  getIt.registerFactory<GrowthChartViewModel>(
    () => GrowthChartViewModel(getIt<GrowthCurveCalculator>()),
  );
  getIt.registerFactory<ResultShareViewModel>(
    () => ResultShareViewModel(
      getIt<ResultPdfGenerator>(),
      getIt<ResultShareChannel>(),
    ),
  );
  getIt.registerFactory<ProfileViewModel>(
    () => ProfileViewModel(
      getIt<ProfileRepository>(),
      getIt<ProfilePhotoPicker>(),
    ),
  );
}
