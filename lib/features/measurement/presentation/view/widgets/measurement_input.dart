import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class MeasurementInput extends StatelessWidget {
  const MeasurementInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.keyboardType,
    required this.inputFormatters,
    this.textInputAction,
    this.onSubmitted,
    this.hintText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  final TextInputType keyboardType;
  final List<TextInputFormatter> inputFormatters;

  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  final String? hintText;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,

        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          fontFamily: 'JetBrains Mono',
          color: Color(0xFF101820),
        ),

        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            fontFamily: 'JetBrains Mono',
            color: Color(0xFF9AA8B5),
          ),

          filled: true,
          fillColor: const Color(0xFFFAFBFC),

          contentPadding: EdgeInsets.zero,

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDDE5EC)),
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDDE5EC)),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF206B7B), width: 1.5),
          ),
        ),
      ),
    );
  }
}

class DecimalInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;

    // Permitir campo vacío.
    if (text.isEmpty) {
      return newValue;
    }

    // Permitir solamente números y un separador decimal.
    final valid = RegExp(r'^\d*[.,]?\d{0,1}$').hasMatch(text);

    if (!valid) {
      return oldValue;
    }

    return newValue;
  }
}
