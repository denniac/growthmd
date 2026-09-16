final class Height {
  final double cm;

  const Height._(this.cm);

  factory Height(double cm) {
    if (!cm.isFinite || cm <= 0) {
      throw ArgumentError.value(
        cm,
        'cm',
        'Height must be a finite value greater than zero.',
      );
    }

    return Height._(cm);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Height && cm == other.cm;

  @override
  int get hashCode => cm.hashCode;

  @override
  String toString() => '${cm}cm';
}
