enum GrowthIndicator {
  weightForAge,
  lengthForAge,
  weightForLength,
  bmiForAge,
  headCircumferenceForAge,
  armCircumferenceForAge,
  tricepsSkinfoldForAge,
  subscapularSkinfoldForAge,
  weightForHeight,
}

extension GrowthIndicatorX on GrowthIndicator {
  bool get isAgeBased => switch (this) {
    GrowthIndicator.weightForAge ||
    GrowthIndicator.lengthForAge ||
    GrowthIndicator.bmiForAge ||
    GrowthIndicator.headCircumferenceForAge ||
    GrowthIndicator.armCircumferenceForAge ||
    GrowthIndicator.tricepsSkinfoldForAge ||
    GrowthIndicator.subscapularSkinfoldForAge => true,

    GrowthIndicator.weightForLength || GrowthIndicator.weightForHeight => false,
  };

  /// Whether WHO restricts the Box-Cox LMS transformation to `|z| <= 3` and
  /// linearizes extreme tails using the `±2` to `±3` SD interval (`SD23`).
  bool get usesRestrictedLms => switch (this) {
    GrowthIndicator.lengthForAge ||
    GrowthIndicator.headCircumferenceForAge => false,

    GrowthIndicator.weightForAge ||
    GrowthIndicator.bmiForAge ||
    GrowthIndicator.weightForLength ||
    GrowthIndicator.weightForHeight ||
    GrowthIndicator.armCircumferenceForAge ||
    GrowthIndicator.tricepsSkinfoldForAge ||
    GrowthIndicator.subscapularSkinfoldForAge => true,
  };
}
