import 'dart:convert';

import 'package:growthmd/core/storage/local_store.dart';
import 'package:growthmd/features/measurement/adapter/models/measurement_record_json.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/application/measurement_repository.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurement_record.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';

/// The saved measurement rounds, kept on the device as one JSON document.
///
/// A document is enough for the MVP: the rounds are read as a whole for the
/// history and filtered by patient for the trajectory, and the dataset of a
/// paediatric consultation is small. When it stops being enough, this class is
/// the only one that has to change.
class MeasurementLocalDeviceRepository implements MeasurementRepository {
  MeasurementLocalDeviceRepository({
    required this.store,
    this.clock = DateTime.now,
  });

  static const String _storageKey = 'growthmd.measurements.v1';

  final LocalStore store;
  final DateTime Function() clock;

  @override
  Future<MeasurementRecord> save({
    required int patientId,
    required Measurements measurements,
    required GrowthResult result,
  }) async {
    final records = await _readAll();

    final record = MeasurementRecord(
      id: _newId(),
      patientId: patientId,
      measurements: measurements,
      result: result,
    );

    await _writeAll([...records, record]);

    return record;
  }

  @override
  Future<List<MeasurementRecord>> getAll() async {
    final records = await _readAll();

    return List.unmodifiable(_newestFirst(records));
  }

  @override
  Future<List<MeasurementRecord>> getForPatient(int patientId) async {
    final records = await _readAll();

    final forPatient = records
        .where((record) => record.patientId == patientId)
        .toList(growable: false);

    return List.unmodifiable(_oldestFirst(forPatient));
  }

  Future<List<MeasurementRecord>> _readAll() async {
    final raw = await store.read(_storageKey);

    if (raw == null) return const [];

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        throw const FormatException('The measurement store is not a list.');
      }

      return decoded
          .map(
            (entry) => MeasurementRecordJson.fromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
    } on Object catch (error) {
      throw MeasurementStorageException(
        'The saved measurements could not be read: $error',
      );
    }
  }

  Future<void> _writeAll(List<MeasurementRecord> records) async {
    try {
      final encoded = jsonEncode(
        records.map(MeasurementRecordJson.toJson).toList(growable: false),
      );

      await store.write(_storageKey, encoded);
    } on Object catch (error) {
      throw MeasurementStorageException(
        'The measurement could not be saved: $error',
      );
    }
  }

  /// A sortable identifier that also keeps the insertion order deterministically
  /// when two rounds share a millisecond.
  String _newId() => '${clock().microsecondsSinceEpoch}';

  static List<MeasurementRecord> _newestFirst(List<MeasurementRecord> records) {
    final sorted = [...records]
      ..sort((a, b) {
        final byDate = b.recordedAt.compareTo(a.recordedAt);

        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });

    return sorted;
  }

  static List<MeasurementRecord> _oldestFirst(List<MeasurementRecord> records) {
    final sorted = [...records]
      ..sort((a, b) {
        final byDate = a.recordedAt.compareTo(b.recordedAt);

        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });

    return sorted;
  }
}
