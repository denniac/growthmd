final class Measurements {
  final double weight;
  final double height;
  final double? headCircumference;

  const Measurements({
    required this.weight,
    required this.height,
    this.headCircumference,
  });

  @override
  String toString() =>
      'weight=$weight; height=$height; headCircumference=$headCircumference';
}
