import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/profile/adapter/profile_local_device_repository.dart';
import 'package:growthmd/features/profile/domain/professional_profile.dart';

import '../../../support/fake_local_store.dart';

void main() {
  group('ProfileLocalDeviceRepository', () {
    test('returns ProfessionalProfile.empty when nothing is stored', () async {
      final repo = ProfileLocalDeviceRepository(store: FakeLocalStore());

      final profile = await repo.getProfile();

      expect(profile, ProfessionalProfile.empty);
      expect(profile.isConfigured, isFalse);
      expect(profile.initials, isNull);
    });

    test(
      'persists and restores normalized profile details and photoPath',
      () async {
        final store = FakeLocalStore();
        final repo = ProfileLocalDeviceRepository(store: store);

        final saved = await repo.saveProfile(
          const ProfessionalProfile(
            fullName: '  Dra. Camila Torres  ',
            subtitle: ' Pediatría · RM 12345 ',
            photoPath: ' /tmp/avatar.jpg ',
          ),
        );

        expect(saved.fullName, 'Dra. Camila Torres');
        expect(saved.subtitle, 'Pediatría · RM 12345');
        expect(saved.photoPath, '/tmp/avatar.jpg');
        expect(saved.initials, 'DT');

        final restored = await ProfileLocalDeviceRepository(
          store: store,
        ).getProfile();
        expect(restored, saved);
      },
    );

    test('recovers safely as empty when stored JSON is malformed', () async {
      final store = FakeLocalStore();
      store.values[ProfileLocalDeviceRepository.storageKey] = '{not valid json';
      final repo = ProfileLocalDeviceRepository(store: store);

      expect(await repo.getProfile(), ProfessionalProfile.empty);

      store.values[ProfileLocalDeviceRepository.storageKey] = '["array"]';
      expect(await repo.getProfile(), ProfessionalProfile.empty);
    });
  });
}
