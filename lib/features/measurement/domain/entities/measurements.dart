final class Measurements {
  const Measurements({
    required this.weight,
    required this.height,
    this.headCircumference,
  });

  final double weight;
  final double height;
  final double? headCircumference;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Measurements &&
          other.weight == weight &&
          other.height == height &&
          other.headCircumference == headCircumference;

  @override
  int get hashCode => Object.hash(weight, height, headCircumference);

  @override
  String toString() =>
      'weight=$weight; height=$height; headCircumference=$headCircumference';
}
