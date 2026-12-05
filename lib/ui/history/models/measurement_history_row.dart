import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/domain/entities/measurement_record.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:intl/intl.dart';

/// One saved measurement round, flattened for the history list.
///
/// The row keeps the record and its patient because opening it has to restore
/// the round in the session state; everything else is already formatted here, so
/// the card stays a printer.
final class MeasurementHistoryRow {
  const MeasurementHistoryRow({
    required this.patient,
    required this.record,
    required this.patientName,
    required this.dateLabel,
    required this.ageLabel,
    required this.summary,
    required this.sex,
    required this.status,
  });

  factory MeasurementHistoryRow.fromRecord({
    required MeasurementRecord record,
    Patient? patient,
  }) {
    final owner =
        patient ??
        Patient(
          id: record.patientId,
          fullName: 'Paciente ${record.patientId}',
          birthDate: record.result.profile.birthDate,
          sex: record.result.profile.sex,
        );

    return MeasurementHistoryRow(
      patient: owner,
      record: record,
      patientName: owner.fullName,
      dateLabel: _dateFormat.format(record.recordedAt),
      ageLabel: exactAgeLabel(
        birthDate: record.result.profile.birthDate,
        measurementDate: record.recordedAt,
      ),
      summary: _summaryOf(record.measurements),
      sex: owner.sex,
      status: _worstStatusOf(record),
    );
  }

  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd HH:mm');

  final Patient patient;

  final MeasurementRecord record;

  final String patientName;

  final String dateLabel;

  final String ageLabel;

  /// `7.4 kg · 68 cm · PC 42.0 cm`, the readings the round was scored from.
  final String summary;

  final Sex sex;

  /// The most severe state of the round, so the list answers "does this round
  /// need attention?" before it is opened. The cards inside still report each
  /// indicator separately.
  final GrowthStatus status;
}

String _summaryOf(Measurements measurements) {
  final parts = <String>[
    '${_number(measurements.weight, 1)} kg',
    '${_number(measurements.height, 0)} cm',
  ];

  if (measurements.headCircumference case final head?) {
    parts.add('PC ${_number(head, 1)} cm');
  }

  if (measurements.armCircumference case final arm?) {
    parts.add('PB ${_number(arm, 1)} cm');
  }

  if (measurements.tricepsSkinfold case final triceps?) {
    parts.add('PT ${_number(triceps, 1)} mm');
  }

  if (measurements.subscapularSkinfold case final subscapular?) {
    parts.add('PS ${_number(subscapular, 1)} mm');
  }

  return parts.join(' · ');
}

String _number(double value, int decimals) {
  final fixed = value.toStringAsFixed(decimals);

  if (!fixed.contains('.')) return fixed;

  return fixed
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

GrowthStatus _worstStatusOf(MeasurementRecord record) {
  var worst = GrowthStatus.normal;

  for (final point in record.result.points) {
    if (point.status.index > worst.index) worst = point.status;
  }

  return worst;
}
