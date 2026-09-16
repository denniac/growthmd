final class Age {
  final int _days;

  const Age._(this._days);

  factory Age.fromDays(int days) {
    if (days < 0) {
      throw ArgumentError.value(days, 'days', 'Age cannot be negative.');
    }

    return Age._(days);
  }

  factory Age.fromDates({
    required DateTime birthDate,
    required DateTime measurementDate,
  }) {
    final days = measurementDate.difference(birthDate).inDays;

    if (days < 0) {
      throw ArgumentError('Measurement date cannot be before birth date.');
    }

    return Age._(days);
  }

  int get days => _days;

  int get months => _days ~/ 30;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Age && _days == other._days;

  @override
  int get hashCode => _days.hashCode;

  @override
  String toString() => 'Age($_days days)';
}
