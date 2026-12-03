import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/growth_chart_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_card.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_chart_scales.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_theme.dart';
import 'package:provider/provider.dart';

/// The WHO growth chart of the round on screen.
///
/// It reads the curves through [GrowthChartViewModel] rather than building them
/// itself: the chart is not a view model and cannot read the bundled standards.
class GrowthChartSection extends StatefulWidget {
  final GrowthResult result;

  /// The patient's saved points, oldest first. It is what turns the single
  /// round into a trajectory when the history holds more than one.
  final List<GrowthPoint> trajectory;

  const GrowthChartSection({
    super.key,
    required this.result,
    this.trajectory = const [],
  });

  @override
  State<GrowthChartSection> createState() => _GrowthChartSectionState();
}

class _GrowthChartSectionState extends State<GrowthChartSection> {
  @override
  void initState() {
    super.initState();
    _showCurvesOf(widget.result);
  }

  @override
  void didUpdateWidget(GrowthChartSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.result, widget.result) ||
        !identical(oldWidget.trajectory, widget.trajectory)) {
      _showCurvesOf(widget.result);
    }
  }

  /// The results page rebuilds on every state change of the round, so the load
  /// lives here, where a new result is a real event, instead of in `build`.
  ///
  /// Reading the standards publishes state, and a widget cannot mark its
  /// provider dirty while the tree is still building, so the read waits for the
  /// frame that asked for it.
  void _showCurvesOf(GrowthResult result) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      unawaited(
        context.read<GrowthChartViewModel>().show(
          result,
          trajectory: widget.trajectory,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<GrowthChartViewModel>();
    final selected = viewModel.selected;

    return GrowthChartCard(
      selected: selected,
      onIndicatorSelected: (indicator) {
        unawaited(viewModel.select(indicator));
      },
      chart: _chartArea(viewModel),
    );
  }

  Widget _chartArea(GrowthChartViewModel viewModel) {
    final error = viewModel.errorMessage;

    if (error != null) return _ChartMessage(error);

    final data = viewModel.data;

    if (data == null) {
      return const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return GrowthChart(
      data: data,
      scale: GrowthChartScales.forIndicator(viewModel.selected),
      unit: GrowthChartScales.unitFor(viewModel.selected),
    );
  }
}

/// Why there is no curve to read. The WHO coverage of an indicator is a fact
/// about the standards, so the message is shown as the calculator reported it.
class _ChartMessage extends StatelessWidget {
  final String message;

  const _ChartMessage(this.message);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            height: 1.4,
            color: GrowthChartTheme.subtleText,
          ),
        ),
      ),
    );
  }
}
