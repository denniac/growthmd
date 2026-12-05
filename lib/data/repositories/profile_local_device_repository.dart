import 'dart:convert';

import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/core/storage/local_store.dart';
import 'package:growthmd/features/profile/application/profile_repository.dart';
import 'package:growthmd/features/profile/domain/professional_profile.dart';

/// Persists the professional's local profile in [LocalStore].
class ProfileLocalDeviceRepository implements ProfileRepository {
  const ProfileLocalDeviceRepository({required this.store});

  static const String storageKey = 'growthmd.profile.v1';

  final LocalStore store;

  @override
  Future<ProfessionalProfile> getProfile() async {
    final raw = await store.read(storageKey);

    if (raw == null || raw.trim().isEmpty) {
      return ProfessionalProfile.empty;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        logger.w('Ignoring malformed stored profile JSON.');
        return ProfessionalProfile.empty;
      }

      final fullName = (decoded['fullName'] as String? ?? '').trim();
      final subtitle = (decoded['subtitle'] as String? ?? '').trim();
      final rawPhotoPath = (decoded['photoPath'] as String?)?.trim();
      final photoPath = (rawPhotoPath == null || rawPhotoPath.isEmpty)
          ? null
          : rawPhotoPath;

      return ProfessionalProfile(
        fullName: fullName,
        subtitle: subtitle,
        photoPath: photoPath,
      );
    } on FormatException catch (error) {
      logger.w('Ignoring unreadable stored profile JSON: $error');
      return ProfessionalProfile.empty;
    }
  }

  @override
  Future<ProfessionalProfile> saveProfile(ProfessionalProfile profile) async {
    final normalized = ProfessionalProfile(
      fullName: profile.fullName.trim(),
      subtitle: profile.subtitle.trim(),
      photoPath: profile.photoPath?.trim().isEmpty ?? true
          ? null
          : profile.photoPath!.trim(),
    );

    final encoded = jsonEncode(<String, Object?>{
      'fullName': normalized.fullName,
      'subtitle': normalized.subtitle,
      'photoPath': normalized.photoPath,
    });

    await store.write(storageKey, encoded);

    return normalized;
  }
}
