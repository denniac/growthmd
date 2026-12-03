import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_series.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_theme.dart';

/// The conventions of the chart, written out.
///
/// Each entry is built from the same descriptor the chart draws with and the
/// readout repeats, so a mark here is the line the reader will meet on the
/// graph and beside a number.
class GrowthChartLegend extends StatelessWidget {
  const GrowthChartLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        const _LegendItem(
          convention: GrowthChartConvention.p3,
          label: 'P3 / P97',
        ),
        const _LegendItem(
          convention: GrowthChartConvention.p15,
          label: 'P15 / P85',
        ),
        const _LegendItem(convention: GrowthChartConvention.p50, label: 'P50'),
        const _LegendItem(
          convention: GrowthChartConvention.patient,
          label: 'Paciente',
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final GrowthChartConvention convention;
  final String label;

  const _LegendItem({required this.convention, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GrowthChartMark(
          convention,
          width: 20,
          height: 8,
          strokeWidth: 1.5,
          radius: 4,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: GrowthChartTheme.subtleText,
          ),
        ),
      ],
    );
  }
}
