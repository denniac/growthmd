final class Weight {
  final double kg;

  const Weight._(this.kg);

  factory Weight(double kg) {
    if (!kg.isFinite || kg <= 0) {
      throw ArgumentError.value(
        kg,
        'kg',
        'Weight must be a finite value greater than zero.',
      );
    }

    return Weight._(kg);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Weight && kg == other.kg;

  @override
  int get hashCode => kg.hashCode;

  @override
  String toString() => '${kg}kg';
}
