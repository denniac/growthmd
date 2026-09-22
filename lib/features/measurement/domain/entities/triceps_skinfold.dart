final class TricepsSkinfold {
  final double centimeters;

  const TricepsSkinfold(this.centimeters);

  factory TricepsSkinfold.fromCentimeters(double centimeters) {
    if (centimeters <= 0) {
      throw ArgumentError.value(
        centimeters,
        'centimeters',
        'Triceps skinfold must be greater than zero.',
      );
    }

    return TricepsSkinfold(centimeters);
  }
}
