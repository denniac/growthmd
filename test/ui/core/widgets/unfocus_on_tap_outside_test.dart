import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/core/ui/widgets/unfocus_on_tap_outside.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('tapping blank space unfocuses a focused TextField', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => UnfocusOnTapOutside(child: child!),
        home: Scaffold(
          body: Column(
            children: [
              const Text('Encabezado'),
              TextField(focusNode: focusNode),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.tap(find.text('Encabezado'));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
  });

  testWidgets('tapping another TextField moves focus directly', (tester) async {
    final focusNodeA = FocusNode();
    final focusNodeB = FocusNode();
    addTearDown(focusNodeA.dispose);
    addTearDown(focusNodeB.dispose);

    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => UnfocusOnTapOutside(child: child!),
        home: Scaffold(
          body: Column(
            children: [
              TextField(key: const Key('field_a'), focusNode: focusNodeA),
              TextField(key: const Key('field_b'), focusNode: focusNodeB),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('field_a')));
    await tester.pump();
    expect(focusNodeA.hasFocus, isTrue);
    expect(focusNodeB.hasFocus, isFalse);

    await tester.tap(find.byKey(const Key('field_b')));
    await tester.pump();
    expect(focusNodeA.hasFocus, isFalse);
    expect(focusNodeB.hasFocus, isTrue);
  });

  testWidgets(
    'tapping a button unfocuses the TextField and fires on first tap',
    (tester) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      var taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => UnfocusOnTapOutside(child: child!),
          home: Scaffold(
            body: Column(
              children: [
                TextField(focusNode: focusNode),
                FilledButton(
                  onPressed: () => taps++,
                  child: const Text('Enviar'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.text('Enviar'));
      await tester.pump();
      expect(focusNode.hasFocus, isFalse);
      expect(taps, 1);
    },
  );

  testWidgets(
    'Autocomplete selects tapped option and unfocuses on blank-space tap',
    (tester) async {
      String? selectedOption;
      final focusNode = FocusNode();
      final controller = TextEditingController();
      addTearDown(focusNode.dispose);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => UnfocusOnTapOutside(child: child!),
          home: Scaffold(
            body: Column(
              children: [
                const Text('Área vacía'),
                RawAutocomplete<String>(
                  textEditingController: controller,
                  focusNode: focusNode,
                  optionsBuilder: (value) =>
                      const ['Ana Ruiz', 'Sofía Núñez'].where(
                        (option) => option.toLowerCase().contains(
                          value.text.toLowerCase(),
                        ),
                      ),
                  onSelected: (option) => selectedOption = option,
                  fieldViewBuilder:
                      (context, fieldController, fieldFocusNode, _) =>
                          TextField(
                            controller: fieldController,
                            focusNode: fieldFocusNode,
                          ),
                  optionsViewBuilder: (context, onSelected, options) => Align(
                    alignment: Alignment.topLeft,
                    child: Material(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final option in options)
                            ListTile(
                              title: Text(option),
                              onTap: () => onSelected(option),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Ana');
      await tester.pumpAndSettle();
      expect(find.text('Ana Ruiz'), findsOneWidget);

      await tester.tap(find.text('Ana Ruiz'));
      await tester.pumpAndSettle();
      expect(selectedOption, 'Ana Ruiz');

      await tester.enterText(find.byType(TextField), 'Sof');
      await tester.pumpAndSettle();
      expect(find.text('Sofía Núñez'), findsOneWidget);
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.text('Área vacía'));
      await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isFalse);
      expect(find.text('Sofía Núñez'), findsNothing);
    },
  );

  testWidgets(
    'tapping blank space inside a modal bottom sheet unfocuses its TextField',
    (tester) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);

      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => UnfocusOnTapOutside(child: child!),
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Título del sheet'),
                          TextField(focusNode: focusNode),
                        ],
                      ),
                    ),
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.text('Título del sheet'));
      await tester.pump();
      expect(focusNode.hasFocus, isFalse);
    },
  );
}
