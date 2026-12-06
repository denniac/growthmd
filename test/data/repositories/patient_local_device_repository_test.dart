import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/data/repositories/patient_local_device_repository.dart';
import 'package:growthmd/domain/models/patient.dart';

import '../../support/fake_local_store.dart';

void main() {
  group('PatientLocalDeviceRepository', () {
    late FakeLocalStore store;
    late PatientLocalDeviceRepository repository;

    setUp(() {
      store = FakeLocalStore();
      repository = PatientLocalDeviceRepository(
        store: store,
        clock: () => DateTime(2026, 11, 3),
      );
    });

    test('starts with an empty roster', () async {
      expect(await repository.getPatients(), isEmpty);
      expect(store.values['growthmd.patients.v1'], '[]');
    });

    test('ignores legacy NUIP field when reading an older roster', () async {
      store.values['growthmd.patients.v1'] =
          '[{"id":1000000001,"name":"Ana Ruiz","nuip":"0012345678",'
          '"birthDate":"2024-03-01","sex":"female"}]';

      final patients = await repository.getPatients();

      expect(patients.single.id, 1000000001);
      expect(patients.single.fullName, 'Ana Ruiz');
      expect(patients.single.birthDate, DateTime(2024, 3, 1));
      expect(patients.single.sex, Sex.female);
    });

    test(
      'persists newly created patients across repository instances',
      () async {
        final created = await repository.createPatient(
          fullName: '  Ana Ruiz  ',
          birthDate: DateTime(2024, 3, 1, 12),
          sex: Sex.female,
        );
        final restoredRepository = PatientLocalDeviceRepository(store: store);

        expect(created.id, 1000000001);
        expect(created.fullName, 'Ana Ruiz');
        expect(created.birthDate, DateTime(2024, 3, 1));
        expect(store.values['growthmd.patients.v1'], isNot(contains('nuip')));
        final restored = await restoredRepository.getPatient(created.id);
        final roster = await restoredRepository.getPatients();

        expect(restored.id, created.id);
        expect(restored.fullName, created.fullName);
        expect(restored.birthDate, created.birthDate);
        expect(restored.sex, created.sex);
        expect(roster.map((patient) => patient.id), [created.id]);
      },
    );
  });
}
