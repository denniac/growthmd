import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/domain/growth/growth_chart_data.dart' as chart;
import 'package:growthmd/features/measurement/domain/entities/growth_curve.dart';
import 'package:growthmd/presentation/widgets/growth_chart/growth_chart.dart';
import 'package:growthmd/presentation/widgets/growth_chart/growth_chart_data_builder.dart';
import 'package:growthmd/presentation/widgets/growth_chart/growth_chart_scales.dart';
import 'package:growthmd/presentation/widgets/growth_chart/growth_chart_series.dart';

/// A two-year weight curve, the shape the WHO tables have for every child.
List<GrowthCurveRow> _weightCurve({int months = 25}) => [
  for (var month = 0; month < months; month++)
    GrowthCurveRow(
      month: month.toDouble(),
      p3: 3.4 + month * 0.11,
      p15: 3.7 + month * 0.115,
      p50: 4.0 + month * 0.12,
      p85: 4.3 + month * 0.125,
      p97: 4.6 + month * 0.13,
    ),
];

chart.GrowthChartData _data({chart.GrowthPoint? patient}) =>
    GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: _weightCurve(),
      patient: patient,
    );

Future<LineChartData> _pumpChart(
  WidgetTester tester, {
  required chart.GrowthChartData data,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 300,
          child: GrowthChart(
            data: data,
            scale: GrowthChartScales.weight,
            unit: 'kg',
          ),
        ),
      ),
    ),
  );

  return tester.widget<LineChart>(find.byType(LineChart)).data;
}

/// Where the chart draws the child's own point, read off the axes it was
/// given: the plot area is the chart minus the room reserved for the titles.
Offset pixelOfPatient(WidgetTester tester, chart.GrowthChartData data) {
  final chartRect = tester.getRect(find.byType(LineChart));
  const leftTitles = 40.0;
  const bottomTitles = 22.0;
  final plot = Rect.fromLTRB(
    chartRect.left + leftTitles,
    chartRect.top,
    chartRect.right,
    chartRect.bottom - bottomTitles,
  );
  final patient = data.patient!;
  final drawn = Offset(
    plot.left + patient.ageMonths / data.maxMonths * plot.width,
    plot.bottom -
        (patient.value - data.minValue) /
            (data.maxValue - data.minValue) *
            plot.height,
  );

  // A point on the last month lands on the border itself, which is outside the
  // chart; the test hovers the last pixel inside it.
  return Offset(
    drawn.dx.clamp(plot.left + 1, plot.right - 1),
    drawn.dy.clamp(plot.top + 1, plot.bottom - 1),
  );
}

void main() {
  testWidgets('draws a line for every reference curve', (tester) async {
    final chartData = await _pumpChart(tester, data: _data());

    // A band with a single point paints no line at all: a curve is a series of
    // months, not the one month the child was measured at.
    for (final bar in chartData.lineBarsData.take(5)) {
      expect(bar.spots.length, greaterThan(1));
      expect(bar.barWidth, greaterThan(0));
    }
  });

  testWidgets('draws the outer bands dashed and the median solid', (
    tester,
  ) async {
    final chartData = await _pumpChart(tester, data: _data());
    final bands = chartData.lineBarsData.take(5).toList();

    expect(bands[0].dashArray, isNotNull, reason: 'P3 is dashed');
    expect(bands[1].dashArray, isNotNull, reason: 'P15 is dashed');
    expect(bands[2].dashArray, isNull, reason: 'P50 is a solid line');
    expect(bands[3].dashArray, isNotNull, reason: 'P85 is dashed');
    expect(bands[4].dashArray, isNotNull, reason: 'P97 is dashed');
  });

  testWidgets('keeps the dashed bands lighter than the median', (tester) async {
    final chartData = await _pumpChart(tester, data: _data());
    final bands = chartData.lineBarsData.take(5).toList();

    expect(
      bands[2].barWidth,
      greaterThan(bands[0].barWidth),
      reason: 'the median is the reference every other band is read against',
    );
  });

  testWidgets('plots the patient as a point with no line of its own', (
    tester,
  ) async {
    final chartData = await _pumpChart(
      tester,
      data: _data(patient: const chart.GrowthPoint(ageMonths: 9, value: 7.9)),
    );

    final patient = chartData.lineBarsData.last;

    expect(patient.spots.single.x, 9);
    expect(patient.spots.single.y, 7.9);
    expect(patient.barWidth, 0, reason: 'a single measurement is not a trend');
    expect(patient.dotData.show, isTrue);
  });

  testWidgets('charts without a patient point', (tester) async {
    final chartData = await _pumpChart(tester, data: _data());

    expect(chartData.lineBarsData, hasLength(5));
  });

  testWidgets('takes the age range from the data, not from a constant', (
    tester,
  ) async {
    final chartData = await _pumpChart(
      tester,
      data: GrowthChartDataBuilder.fromCurve(
        indicator: chart.GrowthChartIndicator.weight,
        rows: _weightCurve(months: 13),
        patient: const chart.GrowthPoint(ageMonths: 30, value: 12),
      ),
    );

    expect(chartData.maxX, 30);
    expect(
      chartData.titlesData.bottomTitles.sideTitles.interval,
      2,
      reason: 'a wider range is labelled as sparsely, not with more numbers',
    );
  });

  testWidgets('labels the X axis in months from zero', (tester) async {
    final chartData = await _pumpChart(tester, data: _data());

    expect(chartData.minX, 0);
    expect(chartData.maxX, GrowthChartDataBuilder.defaultMaxMonths);
  });

  group('the readout on the touched spot', () {
    /// Drives a mouse over the chart, the way the desktop target is read.
    Future<TestGesture> hoverAt(WidgetTester tester, Offset position) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);

      await mouse.addPointer(location: const Offset(-10, -10));
      await mouse.moveTo(position);
      await tester.pumpAndSettle();

      return mouse;
    }

    /// A point outside the chart, to leave it from.
    Offset outsideOf(WidgetTester tester) =>
        tester.getRect(find.byType(LineChart)).bottomRight +
        const Offset(30, 30);

    testWidgets('introduces every value with the mark of its series', (
      tester,
    ) async {
      // The child on the median, in the middle of the chart: one touch then
      // reaches the band above, the band below and the child itself.
      final data = _data(
        patient: const chart.GrowthPoint(ageMonths: 12, value: 5.44),
      );
      await _pumpChart(tester, data: data);
      await hoverAt(tester, pixelOfPatient(tester, data));

      // The reader has to be able to tell P97 from P15 and the child from the
      // median without relying on colour, so each row repeats its convention.
      final marks = tester
          .widgetList<GrowthChartMark>(find.byType(GrowthChartMark))
          .toList();

      expect(
        marks.map((mark) => mark.convention),
        containsAll([
          GrowthChartConvention.p3,
          GrowthChartConvention.p50,
          GrowthChartConvention.p97,
          GrowthChartConvention.patient,
        ]),
      );

      expect(find.textContaining('P50: '), findsOneWidget);
      expect(find.textContaining('Paciente: 5.44 kg'), findsOneWidget);
    });

    testWidgets('reads nothing while nothing is touched', (tester) async {
      await _pumpChart(tester, data: _data());

      expect(find.byType(GrowthChartMark), findsNothing);
      expect(find.textContaining('P50: '), findsNothing);
    });

    testWidgets('closes when the pointer leaves the chart', (tester) async {
      final data = _data(
        patient: const chart.GrowthPoint(ageMonths: 12, value: 5.44),
      );
      await _pumpChart(tester, data: data);

      final mouse = await hoverAt(tester, pixelOfPatient(tester, data));

      expect(find.byType(GrowthChartMark), findsWidgets);

      await mouse.moveTo(outsideOf(tester));
      await tester.pumpAndSettle();

      expect(find.byType(GrowthChartMark), findsNothing);
    });

    testWidgets('stays inside the chart at both ends of the axis', (
      tester,
    ) async {
      for (final month in [0.0, 24.0]) {
        final data = _data(
          patient: chart.GrowthPoint(ageMonths: month, value: 5.44),
        );

        await _pumpChart(tester, data: data);
        final mouse = await hoverAt(tester, pixelOfPatient(tester, data));

        expect(
          find.byKey(const ValueKey('growth-chart-readout')),
          findsOneWidget,
          reason: 'the readout did not open at month $month',
        );

        final readout = tester.getRect(
          find.byKey(const ValueKey('growth-chart-readout')),
        );
        final chartRect = tester.getRect(find.byType(LineChart));

        expect(
          readout.left,
          greaterThanOrEqualTo(chartRect.left - 1),
          reason: 'the readout hangs off the chart at month $month',
        );
        expect(
          readout.right,
          lessThanOrEqualTo(chartRect.right + 1),
          reason: 'the readout hangs off the chart at month $month',
        );

        // The mouse tracker only accepts one pointer at a time.
        await mouse.removePointer();
      }
    });
  });
}
