final class SubscapularSkinfold {
  final double centimeters;

  const SubscapularSkinfold(this.centimeters);

  factory SubscapularSkinfold.fromCentimeters(double centimeters) {
    if (centimeters <= 0) {
      throw ArgumentError.value(
        centimeters,
        'centimeters',
        'Subscapular skinfold must be greater than zero.',
      );
    }

    return SubscapularSkinfold(centimeters);
  }
}
