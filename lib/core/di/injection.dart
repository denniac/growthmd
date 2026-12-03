import 'package:get_it/get_it.dart';
import 'package:growthmd/core/storage/local_store.dart';
import 'package:growthmd/core/storage/shared_preferences_local_store.dart';
import 'package:growthmd/features/consultation/adapter/consultation_mocked_repository.dart';
import 'package:growthmd/features/consultation/application/consultation_repository.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/adapter/datasources/who_standard_data_source.dart';
import 'package:growthmd/features/measurement/adapter/datasources/who_standard_json_data_source.dart';
import 'package:growthmd/features/measurement/adapter/pdf/who_result_pdf_generator.dart';
import 'package:growthmd/features/measurement/adapter/repositories/measurement_local_device_repository.dart';
import 'package:growthmd/features/measurement/adapter/repositories/who_standard_repository_impl.dart';
import 'package:growthmd/features/measurement/adapter/share/device_result_share_channel.dart';
import 'package:growthmd/features/measurement/application/measurement_repository.dart';
import 'package:growthmd/features/measurement/application/result_share_service.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/growth_chart_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/result_share_viewmodel.dart';
import 'package:growthmd/features/patient/adapter/patient_local_device_repository.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/presentation/viewmodel/patient_viewmodel.dart';
import 'package:growthmd/features/profile/adapter/device_profile_photo_picker.dart';
import 'package:growthmd/features/profile/adapter/profile_local_device_repository.dart';
import 'package:growthmd/features/profile/application/profile_photo_picker.dart';
import 'package:growthmd/features/profile/application/profile_repository.dart';
import 'package:growthmd/features/profile/presentation/viewmodel/profile_viewmodel.dart';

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
  getIt.registerLazySingleton<ConsultationRepository>(
    () => ConsultationMockedRepository(
      patientRepository: getIt<PatientRepository>(),
    ),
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
