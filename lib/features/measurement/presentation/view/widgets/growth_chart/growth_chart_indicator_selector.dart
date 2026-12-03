import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_theme.dart';

class GrowthChartIndicatorSelector extends StatelessWidget {
  final GrowthChartIndicator selected;
  final void Function(GrowthChartIndicator) onSelected;

  const GrowthChartIndicatorSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        _buildChip(
          context,
          GrowthChartIndicator.weight,
          'Peso',
          selected == GrowthChartIndicator.weight,
        ),
        _buildChip(
          context,
          GrowthChartIndicator.height,
          'Talla',
          selected == GrowthChartIndicator.height,
        ),
        _buildChip(
          context,
          GrowthChartIndicator.headCircumference,
          'P.Cef.',
          selected == GrowthChartIndicator.headCircumference,
        ),
      ],
    );
  }

  Widget _buildChip(
    BuildContext context,
    GrowthChartIndicator indicator,
    String label,
    bool isSelected,
  ) {
    final bg = isSelected
        ? GrowthChartTheme.selectedBg
        : GrowthChartTheme.unselectedBg;
    final text = isSelected
        ? GrowthChartTheme.selectedText
        : GrowthChartTheme.unselectedText;
    return GestureDetector(
      onTap: () => onSelected(indicator),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: text,
          ),
        ),
      ),
    );
  }
}
