import 'dart:convert';

import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:growthmd/core/storage/local_store.dart';
import 'package:growthmd/features/patient/adapter/models/patient_json.dart';
import 'package:growthmd/features/patient/application/exceptions.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// The patient roster, kept on the device.
///
/// The bundled fixture is a seed, not the roster itself: the first read copies
/// it into the local store, and from then on every patient - seeded or created
/// in the app - lives in the same list and survives a restart. Storing the seed
/// instead of merging it on every read means a patient created in the app can
/// never displace one that came with the fixture.
class PatientLocalDeviceRepository implements PatientRepository {
  PatientLocalDeviceRepository({
    required this.store,
    AssetBundle? bundle,
    this.clock = DateTime.now,
  }) : bundle = bundle ?? rootBundle;

  static const String _storageKey = 'growthmd.patients.v1';

  static const String _seedAsset = 'assets/data/patients.json';

  final LocalStore store;
  final AssetBundle bundle;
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
    required DateTime birthDate,
    required Sex sex,
  }) async {
    final name = fullName.trim();

    if (name.isEmpty) {
      throw ArgumentError.value(fullName, 'fullName', 'The name is required.');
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
      birthDate: birth,
      sex: sex,
    );

    await _writePatients([...patients, patient]);

    return patient;
  }

  /// The first read seeds the local store from the bundled fixture. After that
  /// the store is the single source of truth, including a deliberately emptied
  /// roster.
  Future<List<Patient>> _readPatients() async {
    final raw = await store.read(_storageKey);

    if (raw == null) {
      final seeded = await _readSeed();

      await _writePatients(seeded);

      return seeded;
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

  Future<List<Patient>> _readSeed() async {
    try {
      final response = await bundle.loadString(_seedAsset);
      final decoded = jsonDecode(response);

      if (decoded is! List) {
        throw const FormatException('The seeded roster is not a list.');
      }

      return decoded
          .map(
            (entry) =>
                PatientJson.fromJson(Map<String, dynamic>.from(entry as Map)),
          )
          .toList();
    } on Object catch (error) {
      throw PatientStorageException(
        'The bundled patient roster could not be read: $error',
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

  /// Keeps the ten-digit namespace the fixture uses, so a created patient is
  /// distinguishable from a missing one at a glance and from the seeded ones by
  /// its position in the roster.
  static int _nextId(List<Patient> patients) {
    if (patients.isEmpty) return 1000000001;

    var highest = patients.first.id;

    for (final patient in patients) {
      if (patient.id > highest) highest = patient.id;
    }

    return highest + 1;
  }
}
