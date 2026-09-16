import 'package:growthmd/features/consultation/domain/consultation.dart';
import 'package:growthmd/features/consultation/domain/professional.dart';

abstract interface class ConsultationRepository {
  Future<List<Consultation>> getRecentConsultations(int limit);
  Future<Professional> getLoggedInProfessional();
}
