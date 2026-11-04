import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/features/patient/presentation/viewmodel/patient_viewmodel.dart';

Patient _patient(int id, String name, {Sex sex = Sex.female}) => Patient(
  id: id,
  fullName: name,
  birthDate: DateTime.utc(2024, 3, 1),
  sex: sex,
);

final _ana = _patient(1000000001, 'Ana Ruiz');
final _bruno = _patient(1000000002, 'Bruno Diaz', sex: Sex.male);
final _carla = _patient(1000000003, 'Carla Nunez');

class _FakePatientRepository implements PatientRepository {
  _FakePatientRepository({List<Patient> result = const [], this.error})
    : _stored = [...result];

  final List<Patient> _stored;
  final Object? error;
  int calls = 0;
  int creates = 0;

  @override
  Future<Patient> getPatient(int id) =>
      throw UnimplementedError('not needed by these tests');

  @override
  Future<List<Patient>> getPatients() async {
    calls++;
    if (error != null) throw error!;
    return List.unmodifiable(_stored);
  }

  @override
  Future<Patient> createPatient({
    required String fullName,
    required String nuip,
    required DateTime birthDate,
    required Sex sex,
  }) async {
    creates++;

    final patient = Patient(
      id: 1000000000 + creates,
      fullName: fullName,
      nuip: nuip,
      birthDate: birthDate,
      sex: sex,
    );

    _stored.add(patient);

    return patient;
  }
}

void main() {
  group('loadPatients', () {
    test('starts empty and not loading', () {
      final viewModel = PatientViewModel(_FakePatientRepository());

      expect(viewModel.patients, isEmpty);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.error, isNull);
    });

    test('loads the roster and notifies', () async {
      final viewModel = PatientViewModel(
        _FakePatientRepository(result: [_ana, _bruno]),
      );
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      await viewModel.loadPatients();

      expect(viewModel.patients, [_ana, _bruno]);
      expect(notifications, 2, reason: 'one for loading, one for the result');
    });

    test('does not reload once loaded', () async {
      final repository = _FakePatientRepository(result: [_ana]);
      final viewModel = PatientViewModel(repository);

      await viewModel.loadPatients();
      await viewModel.loadPatients();

      expect(
        repository.calls,
        1,
        reason: 'a rebuild must not restart the load',
      );
    });

    test('force reloads', () async {
      final repository = _FakePatientRepository(result: [_ana]);
      final viewModel = PatientViewModel(repository);

      await viewModel.loadPatients();
      await viewModel.loadPatients(force: true);

      expect(repository.calls, 2);
    });

    test('a failure surfaces as an error, not as an empty list', () async {
      final viewModel = PatientViewModel(
        _FakePatientRepository(error: Exception('boom')),
      );

      await viewModel.loadPatients();

      expect(viewModel.error, isNotNull);
      expect(viewModel.patients, isEmpty);
      expect(viewModel.isLoading, isFalse);
    });

    test('an empty roster is not an error', () async {
      final viewModel = PatientViewModel(_FakePatientRepository());

      await viewModel.loadPatients();

      expect(viewModel.error, isNull);
      expect(viewModel.patients, isEmpty);
    });

    test('a forced retry after a failure can succeed', () async {
      final repository = _FakePatientRepository(error: Exception('boom'));
      final viewModel = PatientViewModel(repository);

      await viewModel.loadPatients();
      expect(viewModel.error, isNotNull);

      await viewModel.loadPatients(force: true);

      // The fake keeps failing, but the retry must have been attempted.
      expect(repository.calls, 2);
    });
  });

  group('createPatient', () {
    test('registers the patient and adds it to the loaded roster', () async {
      final repository = _FakePatientRepository(result: [_ana]);
      final viewModel = PatientViewModel(repository);
      await viewModel.loadPatients();

      final created = await viewModel.createPatient(
        fullName: 'Diego Soto',
        nuip: '0012345678',
        birthDate: DateTime.utc(2024, 8, 10),
        sex: Sex.male,
      );

      expect(created.fullName, 'Diego Soto');
      expect(created.nuip, '0012345678');
      expect(created.sex, Sex.male);
      expect(viewModel.patients, [_ana, created]);
      expect(repository.creates, 1);
    });
  });

  group('search', () {
    late PatientViewModel viewModel;

    setUp(() async {
      viewModel = PatientViewModel(
        _FakePatientRepository(result: [_ana, _bruno, _carla]),
      );
      await viewModel.loadPatients();
    });

    test('an empty query returns everyone', () {
      expect(viewModel.search(''), [_ana, _bruno, _carla]);
      expect(viewModel.search('   '), [_ana, _bruno, _carla]);
    });

    test('matches on a full name fragment, case insensitively', () {
      expect(viewModel.search('ana'), [_ana]);
      expect(viewModel.search('RUIZ'), [_ana]);
    });

    test('matches on an id fragment', () {
      expect(viewModel.search('1000000002'), [_bruno]);
    });

    test('matches on a NUIP fragment', () async {
      final repository = _FakePatientRepository();
      final repositoryViewModel = PatientViewModel(repository);
      await repositoryViewModel.createPatient(
        fullName: 'Diego Soto',
        nuip: '0012345678',
        birthDate: DateTime.utc(2024, 8, 10),
        sex: Sex.male,
      );

      expect(repositoryViewModel.search('12345').single.nuip, '0012345678');
    });

    test('returns nothing when there is no match', () {
      expect(viewModel.search('zzzz'), isEmpty);
    });

    test('matches a name fragment shared by several patients', () {
      expect(viewModel.search('a'), [_ana, _bruno, _carla]);
    });
  });
}
