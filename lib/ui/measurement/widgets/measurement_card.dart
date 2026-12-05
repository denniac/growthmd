import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/control_button.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/measurement_input.dart';

class MeasurementCard extends StatelessWidget {
  const MeasurementCard({
    super.key,
    required this.icon,
    required this.label,
    required this.unit,
    required this.controller,
    required this.focusNode,
    required this.keyboardType,
    required this.inputFormatters,
    required this.onDecrease,
    required this.onIncrease,
    this.textInputAction,
    this.onSubmitted,
    this.hintText,
    this.footer,
  });

  final IconData icon;
  final String label;
  final String unit;

  final TextEditingController controller;
  final FocusNode focusNode;

  final TextInputType keyboardType;
  final List<TextInputFormatter> inputFormatters;

  final VoidCallback? onDecrease;
  final VoidCallback onIncrease;

  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  final String? hintText;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E7EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 11,
                color: const Color.fromRGBO(100, 116, 139, 1),
              ),

              const SizedBox(width: 5),

              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                  color: Color.fromRGBO(100, 116, 139, 1),
                ),
              ),

              const Spacer(),

              Text(
                unit,
                style: const TextStyle(fontSize: 11, color: Color(0xFF8EA5BC)),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              ControlButton(icon: Icons.remove, onPressed: onDecrease),

              const SizedBox(width: 8),

              Expanded(
                child: MeasurementInput(
                  controller: controller,
                  focusNode: focusNode,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  textInputAction: textInputAction,
                  onSubmitted: onSubmitted,
                  hintText: hintText,
                ),
              ),

              const SizedBox(width: 8),

              ControlButton(icon: Icons.add, onPressed: onIncrease),
            ],
          ),
          if (footer != null) ...[const SizedBox(height: 12), footer!],
        ],
      ),
    );
  }
}
