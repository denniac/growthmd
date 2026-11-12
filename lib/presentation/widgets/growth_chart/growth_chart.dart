import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:growthmd/domain/growth/growth_chart_data.dart';
import 'package:growthmd/presentation/widgets/growth_chart/growth_chart_series.dart';
import 'package:growthmd/presentation/widgets/growth_chart/growth_chart_theme.dart';

List<FlSpot> _toFlSpots(List<GrowthPoint> points) {
  return points.map((point) => FlSpot(point.ageMonths, point.value)).toList();
}

/// The growth chart: the WHO reference bands of one indicator and the child's
/// own point on them.
///
/// The readout is drawn here rather than by the tooltip `fl_chart` ships with,
/// because that one can only paint text — it measures its rows with a
/// `TextPainter`, which cannot lay a mark out — so the conventions the reader
/// relies on could not be repeated inside it. The thin touch line and the
/// highlighted spot still come from the chart.
class GrowthChart extends StatefulWidget {
  final GrowthChartData data;
  final GrowthChartScale scale;
  final String unit;

  const GrowthChart({
    super.key,
    required this.data,
    required this.scale,
    required this.unit,
  });

  @override
  State<GrowthChart> createState() => _GrowthChartState();
}

class _GrowthChartState extends State<GrowthChart> {
  /// The values being read, and the spot the readout hangs from, or null while
  /// nothing is being touched.
  _Readout? _readout;

  void _onTouch(FlTouchEvent event, LineTouchResponse? response) {
    final touched = response?.lineBarSpots ?? const <TouchLineBarSpot>[];
    final anchor = event.localPosition;

    // The chart itself decides when an interaction counts: the pointer leaving
    // and, off the desktop, lifting, both end it.
    if (!event.isInterestedForInteractions || anchor == null) {
      setState(() => _readout = null);

      return;
    }

    final rows = touched
        .map((spot) => (convention: _series[spot.barIndex], value: spot.y))
        .toList(growable: false);

    setState(
      () => _readout = rows.isEmpty ? null : (anchor: anchor, rows: rows),
    );
  }

  /// The series in drawing order, so a bar index and a convention are the same
  /// number and no touched spot can be attributed to the wrong band.
  late List<GrowthChartConvention> _series = _readSeries();

  List<GrowthChartConvention> _readSeries() => GrowthChartConvention.values
      .where((convention) => convention.spotsOf(widget.data).isNotEmpty)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();

    _series = _readSeries();
  }

  @override
  void didUpdateWidget(GrowthChart oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.data, widget.data)) {
      _series = _readSeries();
      _readout = null;
    }
  }

  LineChartBarData _barFor(GrowthChartConvention convention) {
    final color = convention.color;

    return LineChartBarData(
      spots: _toFlSpots(convention.spotsOf(widget.data)),
      isCurved: false,
      color: color,
      barWidth: convention.strokeWidthFor(widget.data),
      dashArray: convention.dashArray,
      isStrokeCapRound: false,
      dotData: convention.isDot
          ? FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) =>
                  FlDotCirclePainter(
                    radius: 6,
                    color: color,
                    strokeWidth: 0,
                    strokeColor: color,
                  ),
            )
          : const FlDotData(show: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lineBarsData = <LineChartBarData>[
      for (final convention in _series) _barFor(convention),
    ];

    final readout = _readout;

    return Stack(
      children: [
        LineChart(
          LineChartData(
            minX: 0,
            maxX: widget.data.maxMonths,
            minY: widget.data.minValue,
            maxY: widget.data.maxValue,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: true,
              drawHorizontalLine: true,
              getDrawingHorizontalLine: (value) {
                return FlLine(
                  color: GrowthChartTheme.grid,
                  strokeWidth: 1,
                  dashArray: [2, 2],
                );
              },
              getDrawingVerticalLine: (value) {
                return FlLine(
                  color: GrowthChartTheme.grid,
                  strokeWidth: 1,
                  dashArray: [2, 2],
                );
              },
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  interval: widget.scale.interval,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 9,
                        color: GrowthChartTheme.subtleText,
                      ),
                    );
                  },
                ),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  interval: widget.data.monthInterval.toDouble(),
                  getTitlesWidget: (value, meta) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        value.toInt().toString(),
                        style: const TextStyle(
                          fontSize: 9,
                          color: GrowthChartTheme.subtleText,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineTouchData: LineTouchData(
              touchCallback: _onTouch,
              // The readout below replaces the built-in tooltip, which can only
              // paint text and therefore cannot carry the marks.
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (spots) =>
                    List<LineTooltipItem?>.filled(spots.length, null),
              ),
              getTouchedSpotIndicator: (barData, spotIndexes) {
                return spotIndexes
                    .map(
                      (_) => TouchedSpotIndicatorData(
                        FlLine(
                          color: GrowthChartTheme.touchIndicator,
                          strokeWidth: 1,
                        ),
                        FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, bar, index) {
                            return FlDotCirclePainter(
                              radius: 4,
                              color: bar.color ?? GrowthChartTheme.title,
                              strokeWidth: 2,
                              strokeColor: GrowthChartTheme.background,
                            );
                          },
                        ),
                      ),
                    )
                    .toList();
              },
            ),
            lineBarsData: lineBarsData,
          ),
          duration: const Duration(milliseconds: 250),
        ),
        if (readout != null)
          _GrowthChartReadout(readout: readout, unit: widget.unit),
      ],
    );
  }
}

/// The values being read at the touched spot, with the convention of the series
/// each one belongs to.
typedef _Readout = ({
  Offset anchor,
  List<({GrowthChartConvention convention, double value})> rows,
});

/// What the reader is told about the spot under the pointer.
///
/// Every row is introduced by the mark its series is drawn with: a dashed band,
/// the continuous median, or the round dot of the child. Without it the numbers
/// would be colour-coded only, and a reader who cannot separate the two blues
/// would be comparing P97 against P15.
class _GrowthChartReadout extends StatelessWidget {
  final _Readout readout;
  final String unit;

  const _GrowthChartReadout({required this.readout, required this.unit});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomSingleChildLayout(
        delegate: _ReadoutLayoutDelegate(readout.anchor),
        child: Container(
          key: const ValueKey('growth-chart-readout'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF0F2132),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1A2E45)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final row in readout.rows) ...[
                if (row != readout.rows.first) const SizedBox(height: 4),
                _ReadoutRow(
                  convention: row.convention,
                  value: row.value,
                  unit: unit,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadoutRow extends StatelessWidget {
  final GrowthChartConvention convention;
  final double value;
  final String unit;

  const _ReadoutRow({
    required this.convention,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GrowthChartMark(convention, strokeWidth: 2),
        const SizedBox(width: 6),
        Text(
          '${convention.label}: '
          '${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2)} $unit',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: convention.color,
          ),
        ),
      ],
    );
  }
}

/// Hangs the readout from the touched spot without letting it leave the chart,
/// and puts it below the spot when there is no room above it.
class _ReadoutLayoutDelegate extends SingleChildLayoutDelegate {
  final Offset anchor;

  const _ReadoutLayoutDelegate(this.anchor);

  static const double _margin = 12;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(constraints.biggest);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final room = (size.width - childSize.width).clamp(0.0, double.infinity);
    final roomY = (size.height - childSize.height).clamp(0.0, double.infinity);

    final above = anchor.dy - childSize.height - _margin;
    final top = above < 0 ? anchor.dy + _margin : above;

    return Offset(
      (anchor.dx - childSize.width / 2).clamp(0.0, room),
      math.min(top, roomY),
    );
  }

  @override
  bool shouldRelayout(covariant _ReadoutLayoutDelegate oldDelegate) =>
      oldDelegate.anchor != anchor;
}
