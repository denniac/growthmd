import 'package:get_it/get_it.dart';
import 'package:growthmd/features/consultation/adapter/consultation_mocked_repository.dart';
import 'package:growthmd/features/consultation/application/consultation_repository.dart';
import 'package:growthmd/features/history/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/adapter/who_standard_local_engine_repository.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/patient/presentation/viewmodel/patient_viewmodel.dart';
import 'package:growthmd/features/patient/adapter/patient_local_device_repository.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';

final getIt = GetIt.instance;

void configureDependencies() {
  getIt.registerLazySingleton<PatientRepository>(
    () => PatientLocalDeviceRepository(),
  );
  getIt.registerLazySingleton<ConsultationRepository>(
    () => ConsultationMockedRepository(
      patientRepository: getIt<PatientRepository>(),
    ),
  );
  getIt.registerLazySingleton<WhoStandardRepository>(
    () => WhoStandardLocalEngineRepository(),
  );
  getIt.registerFactory<HistoryViewModel>(
    () =>
        HistoryViewModel(consultationService: getIt<ConsultationRepository>()),
  );
  getIt.registerFactory<PatientViewModel>(
    () => PatientViewModel(getIt<PatientRepository>()),
  );
}
