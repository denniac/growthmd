import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_series.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_theme.dart';

List<FlSpot> _toFlSpots(List<GrowthPoint> points) {
  return points.map((point) => FlSpot(point.ageMonths, point.value)).toList();
}

/// The growth chart: the WHO reference bands of one indicator and the child's
/// own point on them.
///
/// The readout is drawn here rather than by the tooltip `fl_chart` ships with,
/// because that one can only paint text — it measures its rows with a
/// `TextPainter`, which cannot lay a mark out — so the conventions the reader
/// relies on could not be repeated inside it. Built-in touch handling is
/// disabled so tapping or scrubbing a month pins the vertical guide line,
/// highlighted spots, and readout until the user taps outside the chart or the
/// charted data changes.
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

const double _leftTitlesWidth = 40;
const double _bottomTitlesHeight = 22;

class _GrowthChartState extends State<GrowthChart> {
  /// The selected month, vertical anchor, series values, and indicator indices
  /// currently pinned on the chart, or null when nothing is selected.
  _Readout? _readout;

  void _onTouch(FlTouchEvent event, LineTouchResponse? response) {
    final isSelectionEvent = switch (event) {
      FlTapUpEvent() ||
      FlPanStartEvent() ||
      FlPanUpdateEvent() ||
      FlLongPressStart() ||
      FlLongPressMoveUpdate() => true,
      _ => false,
    };

    if (!isSelectionEvent) return;

    final touched = response?.lineBarSpots ?? const <TouchLineBarSpot>[];
    final anchor = event.localPosition;

    if (touched.isEmpty || anchor == null) return;

    // `touchSpotThreshold` is infinite so every grid column hits its nearest
    // month; filter to the nearest touched month so a patient dot at another
    // month is never attributed to the tapped month.
    final selectedMonth = touched.first.x.round();
    final monthSpots = touched
        .where((spot) => spot.x.round() == selectedMonth)
        .toList(growable: false);

    if (monthSpots.isEmpty) return;

    final showingIndicators = <int, List<int>>{
      for (final spot in monthSpots) spot.barIndex: [spot.spotIndex],
    };

    final rows =
        monthSpots
            .map((spot) => (convention: _series[spot.barIndex], value: spot.y))
            .toList(growable: false)
          ..sort(
            (a, b) => _rowPriority(
              a.convention,
            ).compareTo(_rowPriority(b.convention)),
          );

    final current = _readout;
    if (current != null &&
        current.month == selectedMonth &&
        current.rows.length == rows.length &&
        (current.anchorY - anchor.dy).abs() < 1) {
      return;
    }

    setState(() {
      _readout = (
        month: selectedMonth,
        anchorY: anchor.dy,
        rows: rows,
        showingIndicators: showingIndicators,
      );
    });
  }

  void _clearReadout() {
    if (_readout == null) return;
    setState(() => _readout = null);
  }

  static int _rowPriority(GrowthChartConvention convention) =>
      switch (convention) {
        GrowthChartConvention.patient => 0,
        GrowthChartConvention.p97 => 1,
        GrowthChartConvention.p85 => 2,
        GrowthChartConvention.p50 => 3,
        GrowthChartConvention.p15 => 4,
        GrowthChartConvention.p3 => 5,
      };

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

  LineChartBarData _barFor(int barIndex, GrowthChartConvention convention) {
    final color = convention.color;

    return LineChartBarData(
      spots: _toFlSpots(convention.spotsOf(widget.data)),
      isCurved: false,
      color: color,
      barWidth: convention.strokeWidthFor(widget.data),
      dashArray: convention.dashArray,
      isStrokeCapRound: false,
      showingIndicators: _readout?.showingIndicators[barIndex] ?? const [],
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
      for (var i = 0; i < _series.length; i++) _barFor(i, _series[i]),
    ];

    final readout = _readout;

    return TapRegion(
      onTapOutside: (_) => _clearReadout(),
      child: Stack(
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
                    reservedSize: _leftTitlesWidth,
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
                    reservedSize: _bottomTitlesHeight,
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
                handleBuiltInTouches: false,
                touchSpotThreshold: double.infinity,
                touchCallback: _onTouch,
                // The readout below replaces the built-in tooltip, which can
                // only paint text and therefore cannot carry the marks.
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
            _GrowthChartReadout(
              readout: readout,
              maxMonths: widget.data.maxMonths,
              unit: widget.unit,
            ),
        ],
      ),
    );
  }
}

/// The values being read at the selected month, with the convention of the
/// series each one belongs to and the indicator indices pinned on the chart.
typedef _Readout = ({
  int month,
  double anchorY,
  List<({GrowthChartConvention convention, double value})> rows,
  Map<int, List<int>> showingIndicators,
});

/// What the reader is told about the selected month.
///
/// Every row is introduced by the mark its series is drawn with: a dashed band,
/// the continuous median, or the round dot of the child. Without it the numbers
/// would be colour-coded only, and a reader who cannot separate the two blues
/// would be comparing P97 against P15.
class _GrowthChartReadout extends StatelessWidget {
  final _Readout readout;
  final double maxMonths;
  final String unit;

  const _GrowthChartReadout({
    required this.readout,
    required this.maxMonths,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomSingleChildLayout(
        delegate: _ReadoutLayoutDelegate(
          month: readout.month.toDouble(),
          maxMonths: maxMonths,
          anchorY: readout.anchorY,
        ),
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
              Text(
                'Mes ${readout.month}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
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

/// Positions the readout beside the selected month's vertical line without
/// letting it leave the chart.
class _ReadoutLayoutDelegate extends SingleChildLayoutDelegate {
  final double month;
  final double maxMonths;
  final double anchorY;

  const _ReadoutLayoutDelegate({
    required this.month,
    required this.maxMonths,
    required this.anchorY,
  });

  static const double _margin = 12;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(constraints.biggest);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final plotWidth = math.max(0.0, size.width - _leftTitlesWidth);
    final fraction = maxMonths <= 0 ? 0.0 : (month / maxMonths).clamp(0.0, 1.0);
    final lineX = _leftTitlesWidth + fraction * plotWidth;

    final maxLeft = math.max(0.0, size.width - childSize.width);
    final rightCandidate = lineX + _margin;
    final leftCandidate = lineX - childSize.width - _margin;

    final double left;
    if (rightCandidate + childSize.width <= size.width) {
      left = rightCandidate;
    } else if (leftCandidate >= 0) {
      left = leftCandidate;
    } else {
      left = (lineX - childSize.width / 2).clamp(0.0, maxLeft);
    }

    final preferredMaxTop =
        size.height - _bottomTitlesHeight - childSize.height;
    final maxTop = preferredMaxTop >= 0
        ? preferredMaxTop
        : math.max(0.0, size.height - childSize.height);
    final top = (anchorY - childSize.height / 2).clamp(0.0, maxTop);

    return Offset(left, top);
  }

  @override
  bool shouldRelayout(covariant _ReadoutLayoutDelegate oldDelegate) =>
      oldDelegate.month != month ||
      oldDelegate.maxMonths != maxMonths ||
      oldDelegate.anchorY != anchorY;
}
