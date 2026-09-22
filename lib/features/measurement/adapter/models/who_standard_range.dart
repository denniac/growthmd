final class WhoStandardRange {
  const WhoStandardRange({
    required this.min,
    required this.max,
  });

  final double min;
  final double max;

  bool contains(double value) =>
      value >= min && value <= max;

  factory WhoStandardRange.fromKey(String key) {
    final parts = key.split('-');

    if (parts.length != 2) {
      throw FormatException(
        'Invalid WHO standard range: $key',
      );
    }

    final min = double.tryParse(parts[0]);
    final max = double.tryParse(parts[1]);

    if (min == null || max == null || min > max) {
      throw FormatException(
        'Invalid WHO standard range: $key',
      );
    }

    return WhoStandardRange(
      min: min,
      max: max,
    );
  }
}
