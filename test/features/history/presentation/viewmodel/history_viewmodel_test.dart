import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/consultation/application/consultation_repository.dart';
import 'package:growthmd/features/consultation/domain/consultation.dart';
import 'package:growthmd/features/consultation/domain/professional.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

final _patient = Patient(
  id: 1000000001,
  fullName: 'Ana Ruiz',
  birthDate: DateTime.utc(2024, 3, 1),
  sex: Sex.female,
);

final _professional = Professional(
  id: 1,
  fullName: 'Dr. House',
  birthDate: DateTime.utc(1980, 1, 1),
);

final _consultation = Consultation(
  patient: _patient,
  professional: _professional,
  consultationDate: DateTime.utc(2025, 6, 15, 14, 30),
  age: '14 meses',
  weight: '7.4 kg',
  status: PatientConsultationStatus.supervise,
);

class _FakeConsultationRepository implements ConsultationRepository {
  _FakeConsultationRepository({this.result, this.error});

  final List<Consultation>? result;
  final Object? error;
  int calls = 0;

  @override
  Future<List<Consultation>> getRecentConsultations(int limit) async {
    calls++;
    if (error != null) throw error!;
    return result ?? const [];
  }

  @override
  Future<Professional> getLoggedInProfessional() async =>
      throw UnimplementedError('not needed by these tests');
}

void main() {
  group('ConsultationRow', () {
    test('flattens the domain entity into display data', () {
      final row = ConsultationRow.fromConsultation(_consultation);

      expect(row.patientName, 'Ana Ruiz');
      expect(row.age, '14 meses');
      expect(row.weight, '7.4 kg');
      expect(row.sex, Sex.female);
      expect(row.status, PatientConsultationStatus.supervise);
    });

    test('formats the consultation date', () {
      final row = ConsultationRow.fromConsultation(_consultation);

      expect(row.consultationDate, '2025-06-15 14:30');
    });

    test('carries no widgets, so it is usable without a widget tree', () {
      // The view model used to return `RecentConsultationCard` instances and
      // hold a `dart:ui` Color, which forced it to depend on the
      // presentation layer and made it untestable on its own.
      final row = ConsultationRow.fromConsultation(_consultation);

      expect(row, isNot(isA<Widget>()));
    });
  });

  group('loadRecentConsultations', () {
    test('starts empty and not loading', () {
      final viewModel = HistoryViewModel(_FakeConsultationRepository());

      expect(viewModel.rows, isEmpty);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.error, isNull);
    });

    test('maps the consultations and notifies', () async {
      final viewModel = HistoryViewModel(
        _FakeConsultationRepository(result: [_consultation]),
      );
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      await viewModel.loadRecentConsultations();

      expect(viewModel.rows, hasLength(1));
      expect(viewModel.rows.single.patientName, 'Ana Ruiz');
      expect(viewModel.error, isNull);
      expect(notifications, 2, reason: 'one for loading, one for the result');
    });

    test('requests the recent limit', () async {
      final repository = _FakeConsultationRepository();

      await HistoryViewModel(repository).loadRecentConsultations();

      expect(repository.calls, 1);
    });

    test('does not reload once rows are present', () async {
      final repository = _FakeConsultationRepository(result: [_consultation]);
      final viewModel = HistoryViewModel(repository);

      await viewModel.loadRecentConsultations();
      await viewModel.loadRecentConsultations();

      expect(
        repository.calls,
        1,
        reason: 'a rebuild must not restart the load',
      );
    });

    test('force reloads', () async {
      final repository = _FakeConsultationRepository(result: [_consultation]);
      final viewModel = HistoryViewModel(repository);

      await viewModel.loadRecentConsultations();
      await viewModel.loadRecentConsultations(force: true);

      expect(repository.calls, 2);
    });

    test('a failure surfaces as an error, not as an empty list', () async {
      final viewModel = HistoryViewModel(
        _FakeConsultationRepository(error: Exception('boom')),
      );

      await viewModel.loadRecentConsultations();

      expect(viewModel.error, isNotNull);
      expect(viewModel.rows, isEmpty);
      expect(viewModel.isLoading, isFalse);
    });

    test('an empty history is not an error', () async {
      final viewModel = HistoryViewModel(_FakeConsultationRepository());

      await viewModel.loadRecentConsultations();

      expect(viewModel.error, isNull);
      expect(viewModel.rows, isEmpty);
    });
  });
}
