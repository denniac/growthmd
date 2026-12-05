import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/new_measurement_button.dart';

Future<void> _pumpButton(WidgetTester tester, VoidCallback onPressed) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: NewMeasurementButton(onPressed: onPressed),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('prints the label and reports a tap', (tester) async {
    var taps = 0;
    await _pumpButton(tester, () => taps++);

    expect(find.text('← Nueva medición'), findsOneWidget);

    await tester.tap(find.byType(NewMeasurementButton));
    expect(taps, 1);
  });

  testWidgets('is a full-width 58 tall outline with no shadow', (tester) async {
    await _pumpButton(tester, () {});

    final rect = tester.getRect(find.byType(NewMeasurementButton));
    expect(rect.height, NewMeasurementButton.height);
    expect(
      rect.width,
      tester.view.physicalSize.width / tester.view.devicePixelRatio,
    );
    expect(rect.height, 58);

    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(NewMeasurementButton),
        matching: find.byType(Material),
      ),
    );

    // An outline button, not a raised one: the frame is the border, and the
    // fill is the pale field the accent reads on.
    expect(material.elevation, 0);
    expect(material.color, NewMeasurementButton.backgroundColor);

    final shape = material.shape! as RoundedRectangleBorder;
    expect(shape.side.color, NewMeasurementButton.accentColor);
    expect(shape.side.width, NewMeasurementButton.borderWidth);
    final radius = (shape.borderRadius as BorderRadius).topLeft.x;
    expect(radius, NewMeasurementButton.cornerRadius);
  });
}
