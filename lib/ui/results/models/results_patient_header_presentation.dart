import 'package:growthmd/domain/models/growth_result.dart';
import 'package:growthmd/ui/core/formatters/patient_age_formatter.dart';

export 'package:growthmd/ui/core/formatters/patient_age_formatter.dart';

/// Everything the results header prints, already formatted for a reader.
///
/// The header is the one place that says who the percentiles belong to, so the
/// mapper is what turns a result into those words: the age in the calendar units
/// a professional reads an age in, the sex the standards were read for, and the
/// WHO coverage they were read from. `ResultsPatientHeader` stays a printer and
/// never derives a value of its own, so it cannot print an age the calculation
/// did not use.
final class ResultsPatientHeaderPresentation {
  const ResultsPatientHeaderPresentation({
    required this.patientName,
    required this.sexLabel,
    required this.ageLabel,
    required this.referenceLabel,
  });

  /// The header of a round that has already been calculated.
  ///
  /// The age comes from the profile the percentiles were scored with, not from a
  /// fresh reading of the clock, so the header states the age the result belongs
  /// to even when the page is left open past midnight.
  factory ResultsPatientHeaderPresentation.fromResult({
    required GrowthResult result,
    required String patientName,
  }) {
    final profile = result.profile;

    return ResultsPatientHeaderPresentation(
      patientName: patientName,
      sexLabel: profile.sex.label,
      ageLabel: exactAgeLabel(
        birthDate: profile.birthDate,
        measurementDate: profile.measurementDate,
      ),
      referenceLabel: whoCoverageLabel(),
    );
  }

  /// The name the round was measured for.
  final String patientName;

  /// `Masculino`, `Femenino`: the sex the standards were read for.
  final String sexLabel;

  /// `9 meses 12 días`, `2 años 3 meses y 4 días`.
  final String ageLabel;

  /// The age range the bundled WHO tables cover, `0–60 meses`.
  final String referenceLabel;
}
