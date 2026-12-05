import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_indicator_selector.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_legend.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_theme.dart';

/// The frame of the growth chart: header, indicator selector, legend and the
/// chart area itself.
///
/// The chart area is a slot rather than a chart, because the WHO curves may be
/// loading, unreadable or simply not measured yet, and all three of those are
/// the reader's answer rather than an empty graph. The frame stays the same in
/// every one of them.
class GrowthChartCard extends StatelessWidget {
  final Widget chart;
  final GrowthChartIndicator selected;
  final ValueChanged<GrowthChartIndicator> onIndicatorSelected;

  const GrowthChartCard({
    super.key,
    required this.chart,
    required this.selected,
    required this.onIndicatorSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: GrowthChartTheme.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GrowthChartTheme.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'CURVAS DE CRECIMIENTO',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                  color: Color.fromRGBO(100, 116, 139, 1),
                ),
              ),
              const SizedBox(height: 8),
              GrowthChartIndicatorSelector(
                selected: selected,
                onSelected: onIndicatorSelected,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const GrowthChartLegend(),
          const SizedBox(height: 12),
          Expanded(child: chart),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Meses de edad',
              style: TextStyle(
                fontSize: 10,
                color: GrowthChartTheme.subtleText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
