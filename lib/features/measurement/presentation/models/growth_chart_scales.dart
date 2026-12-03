import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart';

/// How often the value axis of each indicator is labelled.
///
/// The bounds of the axis are not here: they depend on the age range being
/// charted, so they travel with the curve in `GrowthChartData`.
class GrowthChartScales {
  static const weight = GrowthChartScale(interval: 5);

  static const height = GrowthChartScale(interval: 10);

  static const headCircumference = GrowthChartScale(interval: 5);

  static GrowthChartScale forIndicator(GrowthChartIndicator indicator) {
    switch (indicator) {
      case GrowthChartIndicator.weight:
        return weight;
      case GrowthChartIndicator.height:
        return height;
      case GrowthChartIndicator.headCircumference:
        return headCircumference;
    }
  }

  static String unitFor(GrowthChartIndicator indicator) {
    switch (indicator) {
      case GrowthChartIndicator.weight:
        return 'kg';
      case GrowthChartIndicator.height:
        return 'cm';
      case GrowthChartIndicator.headCircumference:
        return 'cm';
    }
  }
}
