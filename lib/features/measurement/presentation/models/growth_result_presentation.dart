import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:intl/intl.dart';

/// Everything a result card prints, already formatted for a reader.
///
/// The mapper is the only place that knows how an indicator is named, how many
/// decimals it is read with and how a percentile is worded, so
/// `GrowthResultCard` stays a printer: it never sees an `l`/`m`/`s` triple, a
/// z-score or a percentile as a number, and it never classifies anything. The
/// values are read from the point the calculator already scored, never
/// recomputed, so the card cannot disagree with the WHO calculation.
final class GrowthResultPresentation {
  const GrowthResultPresentation({
    required this.indicator,
    required this.indicatorLabel,
    required this.valueLabel,
    required this.unitLabel,
    required this.zScoreLabel,
    required this.percentileCaption,
    required this.percentileValue,
    required this.medianCaption,
    required this.medianValue,
    required this.referencePosition,
    required this.referenceUnit,
    required this.status,
  });

  /// The indicator the card reports, kept so the list can key it.
  final GrowthIndicator indicator;

  /// `PESO / EDAD`, never `weightForAge`.
  final String indicatorLabel;

  /// The measured value without trailing zeros: `9`, `9.5`, `17.33`.
  final String valueLabel;

  /// The unit the indicator is expressed in, taken from the indicator itself.
  final String unitLabel;

  /// The signed z-score with two decimals: `+1.20`, `−1.97`.
  final String zScoreLabel;

  /// The word the percentile is introduced with, `Percentil`.
  final String percentileCaption;

  /// The percentile as it is read: `22`, or `<1` when the computed percentile is
  /// below one.
  final String percentileValue;

  /// The word the WHO median is introduced with, `Mediana OMS`.
  final String medianCaption;

  /// The WHO median the value was read against: `9.1 kg`.
  final String medianValue;

  /// The exact published position the standard row covers: an age in months for
  /// the age-based indicators, a length in centimeters for the weight-for-length
  /// and weight-for-height ones.
  ///
  /// Every age-based indicator in a round shares one position, so the reader is
  /// told about it once, on the patient card, instead of under every result.
  final double referencePosition;

  /// The unit [referencePosition] is read in: `meses` or `cm`.
  final String referenceUnit;

  /// How the metric was classified, decided in the domain before the view saw
  /// it.
  final GrowthStatus status;

  /// The cards of a whole round, in the order a professional reads them.
  ///
  /// The order is the clinical one and not the order the calculator happened to
  /// compute the points in, so adding an indicator to a round cannot silently
  /// reshuffle the results underneath the reader.
  static List<GrowthResultPresentation> fromResult(GrowthResult result) {
    final cards = result.points
        .map(GrowthResultPresentation.fromPoint)
        .toList();

    cards.sort(
      (a, b) => a.indicator.clinicalOrder.compareTo(b.indicator.clinicalOrder),
    );

    return List.unmodifiable(cards);
  }

  /// The position the whole round was read at, reported once on the patient card.
  ///
  /// The age-based indicators all share the child's age, so their positions
  /// collapse into one and a round reads `Referencia OMS 9 meses`. A
  /// length-based indicator brings its own position and its own unit, so a mixed
  /// round reports both instead of hiding one of them.
  static String referenceSummary(Iterable<GrowthResultPresentation> cards) {
    final positionsByUnit = <String, Set<double>>{};

    for (final card in cards) {
      positionsByUnit
          .putIfAbsent(card.referenceUnit, () => <double>{})
          .add(card.referencePosition);
    }

    if (positionsByUnit.isEmpty) return '';

    final read = positionsByUnit.entries
        .map((entry) {
          final positions = entry.value.toList()..sort();

          return '${positions.map(_positionLabel).join(', ')} ${entry.key}';
        })
        .join('  ·  ');

    final count = positionsByUnit.values.fold(0, (sum, p) => sum + p.length);

    return '${count == 1 ? 'Referencia' : 'Referencias'} OMS $read';
  }

  /// Formats a single scored [GrowthPoint] for a card.
  factory GrowthResultPresentation.fromPoint(GrowthPoint point) {
    final indicator = point.indicator;

    return GrowthResultPresentation(
      indicator: indicator,
      indicatorLabel: indicator.label,
      valueLabel: _valueLabel(point.value, indicator.decimals),
      unitLabel: indicator.unit,
      zScoreLabel: _zScoreLabel(point.zScore),
      percentileCaption: 'Percentil',
      percentileValue: _percentileValue(point.percentile),
      medianCaption: 'Mediana OMS',
      medianValue: '${point.m.toStringAsFixed(1)} ${indicator.unit}',
      referencePosition: point.referencePosition,
      referenceUnit: indicator.isAgeBased ? 'meses' : 'cm',
      status: point.status,
    );
  }
}

/// `9.0 kg` reads as `9 kg` and `17.30` as `17.3`: the precision is the one the
/// indicator is reported at, never the internal precision of the double behind
/// it.
String _valueLabel(double value, int decimals) {
  final fixed = value.toStringAsFixed(decimals);

  if (!fixed.contains('.')) return fixed;

  return fixed
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

/// Always signed, always two decimals, and always with U+2212 rather than a
/// hyphen: the sign carries the direction of the deviation, and a hyphen in a
/// column of numbers is read as a dash.
String _zScoreLabel(double zScore) =>
    '${zScore < 0 ? '−' : '+'}${zScore.abs().toStringAsFixed(2)}';

/// A percentile below one is read as `<1` rather than `0`: rounding it to zero
/// would claim the measurement is exactly the rarest value of the reference,
/// which is not what the calculation returned. Only the wording changes; the
/// computed percentile is left alone.
String _percentileValue(double percentile) =>
    percentile < 1 ? '<1' : percentile.toStringAsFixed(0);

/// The reference the score was read at, in the unit of the indicator axis: an
/// age in months for the age-based indicators, a length in centimeters for the
/// weight-for-length and weight-for-height ones.
///
/// The WHO tables move by a month and by a half month below two years, so the
/// fraction is kept: `9` and `9.5` are different published rows and the reader
/// has to be able to tell them apart.
String _positionLabel(double position) => NumberFormat('0.#').format(position);

/// Presentation of the WHO indicators: the app-facing label, the unit the
/// measurement is expressed in, the decimals it is read with, and where it sits
/// in the clinical reading order.
extension GrowthIndicatorPresentation on GrowthIndicator {
  String get label => switch (this) {
    GrowthIndicator.weightForAge => 'PESO / EDAD',
    GrowthIndicator.lengthForAge => 'TALLA / EDAD',
    GrowthIndicator.bmiForAge => 'IMC / EDAD',
    GrowthIndicator.headCircumferenceForAge => 'PERÍMETRO CEFÁLICO / EDAD',
    GrowthIndicator.weightForLength => 'PESO / TALLA',
    GrowthIndicator.weightForHeight => 'PESO / ESTATURA',
    GrowthIndicator.armCircumferenceForAge => 'P. BRAZAL / EDAD',
    GrowthIndicator.tricepsSkinfoldForAge => 'PLIEGUE TRÍCEPS / EDAD',
    GrowthIndicator.subscapularSkinfoldForAge => 'PLIEGUE SUBESCAPULAR / EDAD',
  };

  String get unit => switch (this) {
    GrowthIndicator.weightForAge ||
    GrowthIndicator.weightForLength ||
    GrowthIndicator.weightForHeight => 'kg',
    GrowthIndicator.lengthForAge ||
    GrowthIndicator.headCircumferenceForAge ||
    GrowthIndicator.armCircumferenceForAge => 'cm',
    GrowthIndicator.bmiForAge => 'kg/m²',
    GrowthIndicator.tricepsSkinfoldForAge ||
    GrowthIndicator.subscapularSkinfoldForAge => 'mm',
  };

  /// BMI is the only derived value, so it is the only one read with two
  /// decimals; everything else is a direct anthropometric measure.
  int get decimals => switch (this) {
    GrowthIndicator.bmiForAge => 2,
    _ => 1,
  };

  /// The order the results are read in: the two measures every round has first,
  /// then the derived BMI, then the perimetric and skinfold measures.
  ///
  /// `weightForHeight` follows `weightForLength` as its standing counterpart, so
  /// the pair a reader is comparing against each other stays adjacent.
  int get clinicalOrder => switch (this) {
    GrowthIndicator.weightForAge => 0,
    GrowthIndicator.lengthForAge => 1,
    GrowthIndicator.weightForLength => 2,
    GrowthIndicator.weightForHeight => 3,
    GrowthIndicator.bmiForAge => 4,
    GrowthIndicator.headCircumferenceForAge => 5,
    GrowthIndicator.armCircumferenceForAge => 6,
    GrowthIndicator.tricepsSkinfoldForAge => 7,
    GrowthIndicator.subscapularSkinfoldForAge => 8,
  };
}

/// The wording of a state, so a card never spells `watch` in its own words.
extension GrowthStatusPresentation on GrowthStatus {
  String get label => switch (this) {
    GrowthStatus.normal => 'NORMAL',
    GrowthStatus.watch => 'VIGILAR',
    GrowthStatus.alert => 'ALERTA',
  };
}

/// The sex the standards were read for, as the summary reports it.
String sexLabel(Sex sex) => switch (sex) {
  Sex.female => 'Femenino',
  Sex.male => 'Masculino',
};

/// "9.6 meses" or "2 años 3 meses", whichever reads better for the age.
String ageLabel(double months) {
  final rounded = double.parse(months.toStringAsFixed(1));

  if (rounded < 24) return '$rounded meses';

  final years = (rounded / 12).floor();
  final remainingMonths = rounded - years * 12;

  return remainingMonths == 0
      ? '$years años'
      : '$years años ${remainingMonths.toStringAsFixed(1)} meses';
}
