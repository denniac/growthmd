import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';

/// Everything a result card prints, already formatted for a reader.
///
/// The mapper is the only place that knows how an indicator is named, how many
/// decimals it is read with and how a percentile is worded, so
/// `GrowthResultCard` stays a printer: it never sees an `l`/`m`/`s` triple, a
/// z-score or a percentile as a number, and it never classifies anything. The
/// values are read from the point the calculator already scored, never
/// recomputed, so the card cannot disagree with the WHO calculation.
///
/// A card prints exactly four levels - the indicator name, the measured value,
/// the percentile beside the z-score and the state - and nothing else. A fact
/// that is one for the whole round, such as the WHO coverage or the position the
/// standards were read at, is stated once by the results band instead of once
/// per card, and a fact that belongs to the curve is left to the chart.
final class GrowthResultPresentation {
  const GrowthResultPresentation({
    required this.indicator,
    required this.indicatorLabel,
    required this.valueLabel,
    required this.unitLabel,
    required this.zScoreLabel,
    required this.percentileLabel,
    required this.status,
    required this.icon,
  });

  /// The indicator the card reports, kept so the row can key it.
  final GrowthIndicator indicator;

  /// `PESO / EDAD`, never `weightForAge`.
  final String indicatorLabel;

  /// The measured value without trailing zeros: `9`, `9.5`, `17.33`.
  final String valueLabel;

  /// The unit the indicator is expressed in, taken from the indicator itself.
  ///
  /// It is printed attached to [valueLabel] as one text, so the pair shares a
  /// baseline and reads as the single value it is; the card never prints a unit
  /// on a line of its own.
  final String unitLabel;

  /// The signed z-score with two decimals: `+1.20`, `−1.97`.
  final String zScoreLabel;

  /// The percentile as it is read beside the z-score: `P65`, or `P<1` when the
  /// computed percentile is below one.
  final String percentileLabel;

  /// How the metric was classified, decided in the domain before the view saw
  /// it.
  final GrowthStatus status;

  final IconData icon;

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

  /// Formats a single scored [GrowthPoint] for a card.
  factory GrowthResultPresentation.fromPoint(GrowthPoint point) {
    final indicator = point.indicator;

    return GrowthResultPresentation(
      indicator: indicator,
      indicatorLabel: indicator.label,
      valueLabel: _valueLabel(point.value, indicator.decimals),
      unitLabel: indicator.unit,
      zScoreLabel: _zScoreLabel(point.zScore),
      percentileLabel: _percentileLabel(point.percentile),
      status: point.status,
      icon: indicator.icon,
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

/// The percentile as the compact form a card has room for: `P65`, never
/// `Percentil 65`, because a card in a row is narrow enough for one word before
/// the value it explains.
///
/// A percentile below one is read as `P<1` rather than `P0`: rounding it to zero
/// would claim the measurement is exactly the rarest value of the reference,
/// which is not what the calculation returned. Only the wording changes; the
/// computed percentile is left alone.
String _percentileLabel(double percentile) =>
    percentile < 1 ? 'P<1' : 'P${percentile.toStringAsFixed(0)}';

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
    GrowthIndicator.armCircumferenceForAge => 'PERÍMETRO BRAZAL / EDAD',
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

  /// One decimal for every indicator, BMI included.
  ///
  /// BMI was the one indicator read with two, and it is also the one whose value
  /// is a five-character number next to the longest unit in the app
  /// (`15.57 kg/m\u00b2`). In a card in a row that line is the only one that has
  /// to be scaled down to fit, so its value was being read a size smaller than
  /// every other card's - a rounding of the type, not of the measurement. The
  /// tenth it drops is below what the WHO reports BMI to anyway.
  int get decimals => 1;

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

  IconData get icon => switch (this) {
    GrowthIndicator.weightForAge => Icons.balance,
    GrowthIndicator.lengthForAge => Icons.height,
    GrowthIndicator.bmiForAge => Icons.calculate_outlined,
    GrowthIndicator.headCircumferenceForAge => Icons.circle_outlined,
    GrowthIndicator.weightForLength => Icons.balance,
    GrowthIndicator.weightForHeight => Icons.balance,
    GrowthIndicator.armCircumferenceForAge => Icons.pan_tool_outlined,
    GrowthIndicator.tricepsSkinfoldForAge => Icons.straighten,
    GrowthIndicator.subscapularSkinfoldForAge => Icons.straighten,
  };
}

/// The wording of a state, so a card never spells `watch` in its own words.
///
/// Sentence case, not the uppercase a filled badge needed: the interpretation is
/// read as a word beside its dot on the white card, where tracked capitals at
/// 12px shout instead of labelling.
extension GrowthStatusPresentation on GrowthStatus {
  String get label => switch (this) {
    GrowthStatus.normal => 'Normal',
    GrowthStatus.watch => 'Vigilar',
    GrowthStatus.alert => 'Alerta',
  };
}
