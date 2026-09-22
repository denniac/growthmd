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
}
