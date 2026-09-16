final class Length {
  final double cm;

  const Length._(this.cm);

  factory Length(double cm) {
    if (!cm.isFinite || cm <= 0) {
      throw ArgumentError.value(
        cm,
        'cm',
        'Length must be a finite value greater than zero.',
      );
    }

    return Length._(cm);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Length && cm == other.cm;

  @override
  int get hashCode => cm.hashCode;

  @override
  String toString() => '${cm}cm';
}
