import 'dart:convert';

import 'package:material_ui/material_ui.dart' show DateUtils;
import 'package:growthmd/core/storage/local_store.dart';
import 'package:growthmd/features/patient/adapter/models/patient_json.dart';
import 'package:growthmd/features/patient/application/exceptions.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// The patient roster, kept on the device.
class PatientLocalDeviceRepository implements PatientRepository {
  PatientLocalDeviceRepository({
    required this.store,
    this.clock = DateTime.now,
  });

  static const String _storageKey = 'growthmd.patients.v1';

  final LocalStore store;
  final DateTime Function() clock;

  @override
  Future<Patient> getPatient(int id) async {
    final patients = await _readPatients();

    for (final patient in patients) {
      if (patient.id == id) return patient;
    }

    throw PatientNotFoundException('Patient not found. Id: $id');
  }

  @override
  Future<List<Patient>> getPatients() async {
    return List.unmodifiable(await _readPatients());
  }

  @override
  Future<Patient> createPatient({
    required String fullName,
    required String nuip,
    required DateTime birthDate,
    required Sex sex,
  }) async {
    final name = fullName.trim();
    final normalizedNuip = nuip.trim();

    if (name.isEmpty) {
      throw ArgumentError.value(fullName, 'fullName', 'The name is required.');
    }

    if (normalizedNuip.isEmpty) {
      throw ArgumentError.value(nuip, 'nuip', 'The NUIP is required.');
    }

    final birth = DateUtils.dateOnly(birthDate);

    if (birth.isAfter(DateUtils.dateOnly(clock()))) {
      throw ArgumentError.value(
        birthDate,
        'birthDate',
        'A birth date cannot be in the future.',
      );
    }

    final patients = await _readPatients();

    final patient = Patient(
      id: _nextId(patients),
      fullName: name,
      nuip: normalizedNuip,
      birthDate: birth,
      sex: sex,
    );

    await _writePatients([...patients, patient]);

    return patient;
  }

  /// Initializes an empty roster on first read; afterward the store is the
  /// single source of truth, including a deliberately emptied roster.
  Future<List<Patient>> _readPatients() async {
    final raw = await store.read(_storageKey);

    if (raw == null) {
      await _writePatients(const []);

      return const [];
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        throw const FormatException('The patient roster is not a list.');
      }

      return decoded
          .map(
            (entry) =>
                PatientJson.fromJson(Map<String, dynamic>.from(entry as Map)),
          )
          .toList();
    } on Object catch (error) {
      throw PatientStorageException(
        'The stored patient roster could not be read: $error',
      );
    }
  }

  Future<void> _writePatients(List<Patient> patients) async {
    try {
      final encoded = jsonEncode(
        patients.map(PatientJson.toJson).toList(growable: false),
      );

      await store.write(_storageKey, encoded);
    } on Object catch (error) {
      throw PatientStorageException(
        'The patient roster could not be saved: $error',
      );
    }
  }

  /// Starts patient IDs in a ten-digit namespace.
  static int _nextId(List<Patient> patients) {
    if (patients.isEmpty) return 1000000001;

    var highest = patients.first.id;

    for (final patient in patients) {
      if (patient.id > highest) highest = patient.id;
    }

    return highest + 1;
  }
}
