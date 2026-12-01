/// How the child's length or height was measured.
///
/// WHO growth standards define recumbent length up to 24 months (`< 731` days)
/// and standing height from 24 months onward (`>= 731` days), with a `0.7 cm`
/// systematic difference between the two postures.
enum LengthMeasurementPosition { recumbent, standing }

final class Measurements {
  const Measurements({
    required this.weight,
    required this.height,
    this.headCircumference,
    this.armCircumference,
    this.tricepsSkinfold,
    this.subscapularSkinfold,
    this.lengthPosition,
  });

  final double weight;
  final double height;
  final double? headCircumference;
  final double? armCircumference;
  final double? tricepsSkinfold;
  final double? subscapularSkinfold;
  final LengthMeasurementPosition? lengthPosition;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Measurements &&
          other.weight == weight &&
          other.height == height &&
          other.headCircumference == headCircumference &&
          other.armCircumference == armCircumference &&
          other.tricepsSkinfold == tricepsSkinfold &&
          other.subscapularSkinfold == subscapularSkinfold &&
          other.lengthPosition == lengthPosition;

  @override
  int get hashCode => Object.hash(
    weight,
    height,
    headCircumference,
    armCircumference,
    tricepsSkinfold,
    subscapularSkinfold,
    lengthPosition,
  );

  @override
  String toString() =>
      'weight=$weight; height=$height; headCircumference=$headCircumference; '
      'armCircumference=$armCircumference; tricepsSkinfold=$tricepsSkinfold; '
      'subscapularSkinfold=$subscapularSkinfold; lengthPosition=$lengthPosition';
}
