import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_legend.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_chart/growth_chart_series.dart';

Future<void> pumpLegend(WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(home: Scaffold(body: GrowthChartLegend())),
  );
}

void main() {
  testWidgets('writes out every convention of the chart', (tester) async {
    await pumpLegend(tester);

    expect(find.text('P3 / P97'), findsOneWidget);
    expect(find.text('P15 / P85'), findsOneWidget);
    expect(find.text('P50'), findsOneWidget);
    expect(find.text('Paciente'), findsOneWidget);
  });

  testWidgets('marks each entry the way the chart draws it', (tester) async {
    await pumpLegend(tester);

    final marks = tester
        .widgetList<GrowthChartMark>(find.byType(GrowthChartMark))
        .toList();

    // The legend, the bands and the readout all read the same descriptors, so
    // a mark here can never promise a line the graph does not draw.
    expect(marks.map((mark) => mark.convention), [
      GrowthChartConvention.p3,
      GrowthChartConvention.p15,
      GrowthChartConvention.p50,
      GrowthChartConvention.patient,
    ]);
  });
}
