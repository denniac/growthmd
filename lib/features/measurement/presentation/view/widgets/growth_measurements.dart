import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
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
  late final TextEditingController _armCircumferenceController;
  late final TextEditingController _tricepsSkinfoldController;
  late final TextEditingController _subscapularSkinfoldController;

  late final FocusNode _weightFocusNode;
  late final FocusNode _heightFocusNode;
  late final FocusNode _headCircumferenceFocusNode;
  late final FocusNode _armCircumferenceFocusNode;
  late final FocusNode _tricepsSkinfoldFocusNode;
  late final FocusNode _subscapularSkinfoldFocusNode;

  LengthMeasurementPosition _lengthPosition =
      LengthMeasurementPosition.recumbent;
  bool _userOverrodePosture = false;
  bool _showAdvanced = false;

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
    _armCircumferenceController = TextEditingController();
    _tricepsSkinfoldController = TextEditingController();
    _subscapularSkinfoldController = TextEditingController();

    _weightFocusNode = FocusNode();
    _heightFocusNode = FocusNode();
    _headCircumferenceFocusNode = FocusNode();
    _armCircumferenceFocusNode = FocusNode();
    _tricepsSkinfoldFocusNode = FocusNode();
    _subscapularSkinfoldFocusNode = FocusNode();

    _setupFocusNode(_weightFocusNode, _weightController);
    _setupFocusNode(_heightFocusNode, _heightController);
    _setupFocusNode(_headCircumferenceFocusNode, _headCircumferenceController);
    _setupFocusNode(_armCircumferenceFocusNode, _armCircumferenceController);
    _setupFocusNode(_tricepsSkinfoldFocusNode, _tricepsSkinfoldController);
    _setupFocusNode(
      _subscapularSkinfoldFocusNode,
      _subscapularSkinfoldController,
    );

    _headCircumferenceController.addListener(_onOptionalFieldChanged);
    _armCircumferenceController.addListener(_onOptionalFieldChanged);
    _tricepsSkinfoldController.addListener(_onOptionalFieldChanged);
    _subscapularSkinfoldController.addListener(_onOptionalFieldChanged);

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
    _armCircumferenceController.clear();
    _tricepsSkinfoldController.clear();
    _subscapularSkinfoldController.clear();
    setState(() {
      _userOverrodePosture = false;
      _lengthPosition = LengthMeasurementPosition.recumbent;
    });
  }

  /// Optional steppers stay disabled while empty, so rebuild whenever their
  /// text changes.
  void _onOptionalFieldChanged() => setState(() {});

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
    _armCircumferenceController.dispose();
    _tricepsSkinfoldController.dispose();
    _subscapularSkinfoldController.dispose();

    _weightFocusNode.dispose();
    _heightFocusNode.dispose();
    _headCircumferenceFocusNode.dispose();
    _armCircumferenceFocusNode.dispose();
    _tricepsSkinfoldFocusNode.dispose();
    _subscapularSkinfoldFocusNode.dispose();

    super.dispose();
  }

  double? _parseValue(String value) =>
      MeasurementViewModel.parseMeasurementValue(value);

  void _selectAll(TextEditingController controller) {
    if (controller.text.isEmpty) return;

    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: controller.text.length,
    );
  }

  void _stepDecimalField(
    TextEditingController controller, {
    required double delta,
    required double defaultValue,
    required double min,
    required double max,
  }) {
    final current = _parseValue(controller.text) ?? defaultValue;
    final next = (current + delta).clamp(min, max);
    controller.text = next.toStringAsFixed(1);
    _selectAll(controller);
  }

  void _changeHeight(double delta) {
    final current = _parseValue(_heightController.text) ?? 30.0;
    final next = (current + delta).clamp(30.0, 250.0);
    final isWhole = (next - next.roundToDouble()).abs() < 1e-9;
    _heightController.text = isWhole
        ? next.toStringAsFixed(0)
        : next.toStringAsFixed(1);
    _selectAll(_heightController);
  }

  static LengthMeasurementPosition _suggestedPosition(PatientProfile? profile) {
    if (profile != null &&
        profile.age.days >= GrowthCalculator.recumbentCutoffDays) {
      return LengthMeasurementPosition.standing;
    }

    return LengthMeasurementPosition.recumbent;
  }

  void _calculate(LengthMeasurementPosition effectivePosition) {
    final validation = context.read<MeasurementViewModel>().validateAndCommit(
      weightText: _weightController.text,
      heightText: _heightController.text,
      headCircumferenceText: _headCircumferenceController.text,
      armCircumferenceText: _armCircumferenceController.text,
      tricepsSkinfoldText: _tricepsSkinfoldController.text,
      subscapularSkinfoldText: _subscapularSkinfoldController.text,
      lengthPosition: effectivePosition,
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
      case MeasurementField.armCircumference:
      case MeasurementField.tricepsSkinfold:
      case MeasurementField.subscapularSkinfold:
        final targetNode = switch (field) {
          MeasurementField.armCircumference => _armCircumferenceFocusNode,
          MeasurementField.tricepsSkinfold => _tricepsSkinfoldFocusNode,
          MeasurementField.subscapularSkinfold => _subscapularSkinfoldFocusNode,
          _ => null,
        };
        if (targetNode == null) return;
        if (!_showAdvanced) {
          setState(() => _showAdvanced = true);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) targetNode.requestFocus();
          });
        } else {
          targetNode.requestFocus();
        }
    }
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MeasurementViewModel>();
    final profile = viewModel.profile;
    final suggested = _suggestedPosition(profile);
    final effectivePosition = _userOverrodePosture
        ? _lengthPosition
        : suggested;
    final postureDiffers = profile != null && effectivePosition != suggested;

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
              onSubmitted: (_) => _heightFocusNode.requestFocus(),
              onDecrease: () => _stepDecimalField(
                _weightController,
                delta: -0.1,
                defaultValue: 0.1,
                min: 0.1,
                max: 200.0,
              ),
              onIncrease: () => _stepDecimalField(
                _weightController,
                delta: 0.1,
                defaultValue: 0.1,
                min: 0.1,
                max: 200.0,
              ),
            ),

            const SizedBox(height: 12),

            MeasurementCard(
              icon: Icons.height,
              label: 'TALLA',
              unit: 'cm',
              controller: _heightController,
              focusNode: _heightFocusNode,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [DecimalInputFormatter()],
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _headCircumferenceFocusNode.requestFocus(),
              onDecrease: () => _changeHeight(-1),
              onIncrease: () => _changeHeight(1),
            ),

            const SizedBox(height: 8),

            _PostureSelector(
              selected: effectivePosition,
              postureDiffersFromAge: postureDiffers,
              onChanged: (position) {
                setState(() {
                  _lengthPosition = position;
                  _userOverrodePosture = true;
                });
              },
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
              textInputAction: _showAdvanced
                  ? TextInputAction.next
                  : TextInputAction.done,
              onSubmitted: (_) {
                if (_showAdvanced) {
                  _armCircumferenceFocusNode.requestFocus();
                } else {
                  _headCircumferenceFocusNode.unfocus();
                }
              },
              onDecrease: _headCircumferenceController.text.isEmpty
                  ? null
                  : () => _stepDecimalField(
                      _headCircumferenceController,
                      delta: -0.1,
                      defaultValue: 30.0,
                      min: 20.0,
                      max: 80.0,
                    ),
              onIncrease: () => _stepDecimalField(
                _headCircumferenceController,
                delta: 0.1,
                defaultValue: 30.0,
                min: 20.0,
                max: 80.0,
              ),
              hintText: '—',
            ),

            const SizedBox(height: 12),

            _AdvancedToggle(
              isExpanded: _showAdvanced,
              onTap: () => setState(() => _showAdvanced = !_showAdvanced),
            ),

            if (_showAdvanced) ...[
              const SizedBox(height: 12),
              MeasurementCard(
                icon: Icons.pan_tool_outlined,
                label: 'PERÍMETRO BRAZAL',
                unit: 'cm',
                controller: _armCircumferenceController,
                focusNode: _armCircumferenceFocusNode,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [DecimalInputFormatter()],
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _tricepsSkinfoldFocusNode.requestFocus(),
                onDecrease: _armCircumferenceController.text.isEmpty
                    ? null
                    : () => _stepDecimalField(
                        _armCircumferenceController,
                        delta: -0.1,
                        defaultValue: 14.0,
                        min: 6.0,
                        max: 30.0,
                      ),
                onIncrease: () => _stepDecimalField(
                  _armCircumferenceController,
                  delta: 0.1,
                  defaultValue: 14.0,
                  min: 6.0,
                  max: 30.0,
                ),
                hintText: '—',
              ),
              const SizedBox(height: 12),
              MeasurementCard(
                icon: Icons.straighten,
                label: 'PLIEGUE TRÍCEPS',
                unit: 'mm',
                controller: _tricepsSkinfoldController,
                focusNode: _tricepsSkinfoldFocusNode,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [DecimalInputFormatter()],
                textInputAction: TextInputAction.next,
                onSubmitted: (_) =>
                    _subscapularSkinfoldFocusNode.requestFocus(),
                onDecrease: _tricepsSkinfoldController.text.isEmpty
                    ? null
                    : () => _stepDecimalField(
                        _tricepsSkinfoldController,
                        delta: -0.1,
                        defaultValue: 8.0,
                        min: 2.0,
                        max: 40.0,
                      ),
                onIncrease: () => _stepDecimalField(
                  _tricepsSkinfoldController,
                  delta: 0.1,
                  defaultValue: 8.0,
                  min: 2.0,
                  max: 40.0,
                ),
                hintText: '—',
              ),
              const SizedBox(height: 12),
              MeasurementCard(
                icon: Icons.straighten,
                label: 'PLIEGUE SUBESCAPULAR',
                unit: 'mm',
                controller: _subscapularSkinfoldController,
                focusNode: _subscapularSkinfoldFocusNode,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [DecimalInputFormatter()],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _subscapularSkinfoldFocusNode.unfocus(),
                onDecrease: _subscapularSkinfoldController.text.isEmpty
                    ? null
                    : () => _stepDecimalField(
                        _subscapularSkinfoldController,
                        delta: -0.1,
                        defaultValue: 6.5,
                        min: 2.0,
                        max: 40.0,
                      ),
                onIncrease: () => _stepDecimalField(
                  _subscapularSkinfoldController,
                  delta: 0.1,
                  defaultValue: 6.5,
                  min: 2.0,
                  max: 40.0,
                ),
                hintText: '—',
              ),
            ],

            const SizedBox(height: 16),

            CalculateButton(
              // Disabled while the WHO standards are being read, so a second
              // round cannot start on top of the one in flight.
              onPressed: viewModel.isCalculating
                  ? null
                  : () => _calculate(effectivePosition),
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

class _PostureSelector extends StatelessWidget {
  const _PostureSelector({
    required this.selected,
    required this.postureDiffersFromAge,
    required this.onChanged,
  });

  final LengthMeasurementPosition selected;
  final bool postureDiffersFromAge;
  final ValueChanged<LengthMeasurementPosition> onChanged;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final helper = selected == LengthMeasurementPosition.standing
        ? 'Ajuste OMS aplicado: +0.7 cm (talla de pie en < 2 años)'
        : 'Ajuste OMS aplicado: −0.7 cm (longitud acostado en ≥ 2 años)';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE1E7EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.accessibility_new,
                size: 11,
                color: Color.fromRGBO(100, 116, 139, 1),
              ),
              SizedBox(width: 5),
              Text(
                'POSICIÓN DE MEDICIÓN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                  color: Color.fromRGBO(100, 116, 139, 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _PosturePill(
                  label: 'Acostado',
                  isSelected: selected == LengthMeasurementPosition.recumbent,
                  activeColor: primary,
                  onTap: () => onChanged(LengthMeasurementPosition.recumbent),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PosturePill(
                  label: 'De pie',
                  isSelected: selected == LengthMeasurementPosition.standing,
                  activeColor: primary,
                  onTap: () => onChanged(LengthMeasurementPosition.standing),
                ),
              ),
            ],
          ),
          if (postureDiffersFromAge) ...[
            const SizedBox(height: 6),
            Text(
              helper,
              style: const TextStyle(fontSize: 11, color: Color(0xFF206B7B)),
            ),
          ],
        ],
      ),
    );
  }
}

class _PosturePill extends StatelessWidget {
  const _PosturePill({
    required this.label,
    required this.isSelected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Material(
        color: isSelected ? activeColor : const Color(0xFFFAFBFC),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected ? activeColor : const Color(0xFFDDE5EC),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF64748B),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdvancedToggle extends StatelessWidget {
  const _AdvancedToggle({required this.isExpanded, required this.onTap});

  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE1E7EC)),
      ),
      child: InkWell(
        key: const Key('advanced_measurements_toggle'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'MEDICIONES AVANZADAS (OPCIONAL)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: Color.fromRGBO(100, 116, 139, 1),
                  ),
                ),
              ),
              Icon(
                isExpanded ? Icons.expand_less : Icons.expand_more,
                size: 18,
                color: const Color.fromRGBO(100, 116, 139, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
