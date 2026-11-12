import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/calculate_button.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/measurement_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/measurement_input.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/measurements_title.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:provider/provider.dart';

class GrowthMeasurements extends StatefulWidget {
  const GrowthMeasurements({
    super.key,
    this.initialWeight = 0,
    this.initialHeight = 0,
    this.initialHeadCircumference,
    this.onCalculate,
  });

  final double initialWeight;
  final double initialHeight;
  final double? initialHeadCircumference;

  /// Invoked after the measurements have been validated and committed to the
  /// session state, so the shell only has to react to a navigation intent.
  final VoidCallback? onCalculate;

  @override
  State<GrowthMeasurements> createState() => _GrowthMeasurementsState();
}

class _GrowthMeasurementsState extends State<GrowthMeasurements> {
  late final TextEditingController _weightController;
  late final TextEditingController _heightController;
  late final TextEditingController _headCircumferenceController;

  late final FocusNode _weightFocusNode;
  late final FocusNode _heightFocusNode;
  late final FocusNode _headCircumferenceFocusNode;

  /// The session state, watched for the one signal this widget acts on: a new
  /// round was started and the fields it owns have to drop what they held.
  late final MeasurementViewModel _viewModel;
  late int _generation;

  @override
  void initState() {
    super.initState();

    _weightController = TextEditingController(
      text: widget.initialWeight.toStringAsFixed(1),
    );

    _heightController = TextEditingController(
      text: widget.initialHeight.toStringAsFixed(0),
    );

    _headCircumferenceController = TextEditingController(
      text: widget.initialHeadCircumference?.toStringAsFixed(1) ?? '',
    );

    _weightFocusNode = FocusNode();
    _heightFocusNode = FocusNode();
    _headCircumferenceFocusNode = FocusNode();

    _setupFocusNode(_weightFocusNode, _weightController);

    _setupFocusNode(_heightFocusNode, _heightController);

    _setupFocusNode(_headCircumferenceFocusNode, _headCircumferenceController);

    _headCircumferenceController.addListener(_onHeadCircumferenceChanged);

    _viewModel = context.read<MeasurementViewModel>();
    _generation = _viewModel.measurementGeneration;
    _viewModel.addListener(_onMeasurementGenerationChanged);
  }

  /// The form owns its text, so a new round cannot reach it through the view
  /// model: it is told the round changed and clears its own controllers.
  void _onMeasurementGenerationChanged() {
    if (_viewModel.measurementGeneration == _generation) return;

    _generation = _viewModel.measurementGeneration;
    _resetFields();
  }

  /// Returns the fields to the values a first round starts from, so a new
  /// measurement never opens on the readings of the one before it.
  void _resetFields() {
    _weightController.text = widget.initialWeight.toStringAsFixed(1);
    _heightController.text = widget.initialHeight.toStringAsFixed(0);
    _headCircumferenceController.text =
        widget.initialHeadCircumference?.toStringAsFixed(1) ?? '';
  }

  /// The head circumference stepper stays disabled while the field is empty,
  /// so the build has to run again whenever the text changes.
  void _onHeadCircumferenceChanged() => setState(() {});

  void _setupFocusNode(FocusNode focusNode, TextEditingController controller) {
    focusNode.addListener(() {
      if (focusNode.hasFocus && controller.text.isNotEmpty) {
        controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );
      }
    });
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onMeasurementGenerationChanged);

    _weightController.dispose();
    _heightController.dispose();
    _headCircumferenceController.dispose();

    _weightFocusNode.dispose();
    _heightFocusNode.dispose();
    _headCircumferenceFocusNode.dispose();

    super.dispose();
  }

  double? _parseValue(String value) =>
      MeasurementViewModel.parseMeasurementValue(value);

  void _selectAll(TextEditingController controller) {
    if (controller.text.isEmpty) {
      return;
    }

    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: controller.text.length,
    );
  }

  void _changeWeight(double value) {
    final current = _parseValue(_weightController.text) ?? 0.1;

    final newValue = (current + value).clamp(0.1, 200.0);

    _weightController.text = newValue.toStringAsFixed(1);

    _selectAll(_weightController);
  }

  void _changeHeight(double value) {
    final current = _parseValue(_heightController.text) ?? 30.0;

    final newValue = (current + value).clamp(30.0, 250.0);

    _heightController.text = newValue.toStringAsFixed(0);

    _selectAll(_heightController);
  }

  void _changeHeadCircumference(double value) {
    final current = _parseValue(_headCircumferenceController.text) ?? 30.0;

    final newValue = (current + value).clamp(20.0, 80.0);

    _headCircumferenceController.text = newValue.toStringAsFixed(1);

    _selectAll(_headCircumferenceController);
  }

  void _calculate() {
    final validation = context.read<MeasurementViewModel>().validateAndCommit(
      weightText: _weightController.text,
      heightText: _heightController.text,
      headCircumferenceText: _headCircumferenceController.text,
    );

    switch (validation) {
      case MeasurementValidationFailure(:final field, :final message):
        _showValidationError(message);
        _focusField(field);
      case MeasurementValidationSuccess():
        // The measurements are committed, so the page takes it from here: it
        // either asks a patient that is not in the roster for their age and
        // sex, or calculates against what the record already says.
        widget.onCalculate?.call();
    }
  }

  void _focusField(MeasurementField field) {
    switch (field) {
      case MeasurementField.weight:
        _weightFocusNode.requestFocus();
      case MeasurementField.height:
        _heightFocusNode.requestFocus();
      case MeasurementField.headCircumference:
        _headCircumferenceFocusNode.requestFocus();
    }
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          children: [
            const MeasurementsTitle(text: 'MEDICIONES'),

            const SizedBox(height: 12),

            MeasurementCard(
              icon: Icons.balance,
              label: 'PESO',
              unit: 'kg',
              controller: _weightController,
              focusNode: _weightFocusNode,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [DecimalInputFormatter()],
              textInputAction: TextInputAction.next,
              onSubmitted: (_) {
                _heightFocusNode.requestFocus();
              },
              onDecrease: () => _changeWeight(-0.1),
              onIncrease: () => _changeWeight(0.1),
            ),

            const SizedBox(height: 12),

            MeasurementCard(
              icon: Icons.height,
              label: 'TALLA',
              unit: 'cm',
              controller: _heightController,
              focusNode: _heightFocusNode,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              onSubmitted: (_) {
                _headCircumferenceFocusNode.requestFocus();
              },
              onDecrease: () => _changeHeight(-1),
              onIncrease: () => _changeHeight(1),
            ),

            const SizedBox(height: 12),

            MeasurementCard(
              icon: Icons.circle_outlined,
              label: 'PERÍMETRO CEFÁLICO',
              unit: 'cm',
              controller: _headCircumferenceController,
              focusNode: _headCircumferenceFocusNode,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [DecimalInputFormatter()],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                _headCircumferenceFocusNode.unfocus();
              },
              onDecrease: _headCircumferenceController.text.isEmpty
                  ? null
                  : () => _changeHeadCircumference(-0.1),
              onIncrease: () => _changeHeadCircumference(0.1),
              hintText: '—',
            ),

            const SizedBox(height: 16),

            CalculateButton(
              // Disabled while the WHO standards are being read, so a second
              // round cannot start on top of the one in flight.
              onPressed: context.watch<MeasurementViewModel>().isCalculating
                  ? null
                  : _calculate,
            ),

            const SizedBox(height: 12),

            Text(
              'Motor local · Sin conexión · Estándares OMS 2006',
              style: TextStyle(fontSize: 10, color: primaryColorLight),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
