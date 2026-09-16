final class HeadCircumference {
  final double cm;

  const HeadCircumference._(this.cm);

  factory HeadCircumference(double cm) {
    if (!cm.isFinite || cm <= 0) {
      throw ArgumentError.value(
        cm,
        'cm',
        'Head circumference must be a finite value greater than zero.',
      );
    }

    return HeadCircumference._(cm);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is HeadCircumference && cm == other.cm;

  @override
  int get hashCode => cm.hashCode;

  @override
  String toString() => '${cm}cm';
}
