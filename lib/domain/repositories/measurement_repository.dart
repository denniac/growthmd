import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurement_record.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';

/// Write and read access to the measurement rounds kept on the device.
///
/// The repository is the only place that knows a round is stored: the calculator
/// stays a pure function over WHO data, and the view models see the resulting
/// [MeasurementRecord]s rather than a storage format.
abstract interface class MeasurementRepository {
  /// Saves one calculated round for [patientId] and returns the record.
  ///
  /// A failed write is thrown, never swallowed: the professional has to know
  /// that the round they just calculated did not reach the device.
  Future<MeasurementRecord> save({
    required int patientId,
    required Measurements measurements,
    required GrowthResult result,
  });

  /// Every saved round, newest first.
  Future<List<MeasurementRecord>> getAll();

  /// The rounds of [patientId], oldest first, so they can be charted as a
  /// trajectory without reversing them again.
  Future<List<MeasurementRecord>> getForPatient(int patientId);
}
