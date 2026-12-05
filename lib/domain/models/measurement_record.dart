import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';

/// One measurement round as it was saved on the device.
///
/// It binds the raw readings to the percentiles they produced and to exactly
/// one patient, which is what lets the history list a round and the chart draw
/// the child's trajectory without recalculating anything from a newer standard.
final class MeasurementRecord {
  const MeasurementRecord({
    required this.id,
    required this.patientId,
    required this.measurements,
    required this.result,
  });

  /// Stable identifier of the saved round, assigned when it was persisted.
  final String id;

  /// The patient the round belongs to.
  final int patientId;

  /// The readings the professional entered.
  final Measurements measurements;

  /// The WHO points those readings produced, with their provenance.
  final GrowthResult result;

  /// When the round was measured, which is also the date the age was derived
  /// at. It comes from the result so the two cannot disagree.
  DateTime get recordedAt => result.profile.measurementDate;

  @override
  String toString() =>
      'MeasurementRecord($id, patient: $patientId, $recordedAt)';
}
