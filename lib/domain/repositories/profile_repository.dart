import 'package:growthmd/features/profile/domain/professional_profile.dart';

/// Persistence contract for the professional's local profile settings.
abstract interface class ProfileRepository {
  Future<ProfessionalProfile> getProfile();

  Future<ProfessionalProfile> saveProfile(ProfessionalProfile profile);
}
