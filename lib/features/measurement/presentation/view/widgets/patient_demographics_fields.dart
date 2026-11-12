import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

class NuipField extends StatelessWidget {
  const NuipField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('patient_nuip_field'),
      controller: controller,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Color(0xFF101820),
      ),
      decoration: InputDecoration(
        labelText: 'NUIP DEL NIÑO',
        labelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: Color.fromRGBO(100, 116, 139, 1),
        ),
        filled: true,
        fillColor: const Color(0xFFFAFBFC),
        contentPadding: const EdgeInsets.all(14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE1E7EC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE1E7EC)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF206B7B), width: 1.5),
        ),
      ),
    );
  }
}

/// The birth date as a read-only field: the date is picked from a calendar and
/// the age beside it is derived from that date, never typed.
class BirthDateField extends StatelessWidget {
  const BirthDateField({
    super.key,
    required this.birthDate,
    required this.derivedAge,
    required this.onTap,
  });

  final DateTime? birthDate;
  final Age? derivedAge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final birthDate = this.birthDate;
    final age = derivedAge;

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE1E7EC)),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: const Icon(Icons.cake_outlined, color: Color(0xFF206B7B)),
        title: const Text(
          'FECHA DE NACIMIENTO',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
            color: Color.fromRGBO(100, 116, 139, 1),
          ),
        ),
        subtitle: Text(
          birthDate == null
              ? 'Selecciona la fecha'
              : formatBirthDate(birthDate),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: birthDate == null
                ? const Color(0xFF94A3B8)
                : const Color(0xFF0F172A),
          ),
        ),
        trailing: age == null
            ? const Icon(Icons.chevron_right, color: Color(0xFF94A3B8))
            : Text(
                describeAge(age),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF206B7B),
                ),
              ),
      ),
    );
  }
}

/// The sex cannot be guessed, so the control starts with nothing selected and
/// blocks the submission until it is.
class SexSelector extends StatelessWidget {
  const SexSelector({super.key, required this.sex, required this.onChanged});

  final Sex? sex;
  final ValueChanged<Sex> onChanged;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SEXO',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
              color: Color.fromRGBO(100, 116, 139, 1),
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: SegmentedButton<Sex>(
              segments: const [
                ButtonSegment(
                  value: Sex.female,
                  label: Text('Femenino'),
                  icon: Icon(Icons.female, size: 18),
                ),
                ButtonSegment(
                  value: Sex.male,
                  label: Text('Masculino'),
                  icon: Icon(Icons.male, size: 18),
                ),
              ],
              selected: {?sex},
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) onChanged(selection.first);
              },
              style: const ButtonStyle(
                visualDensity: VisualDensity(vertical: 1),
                textStyle: WidgetStatePropertyAll(
                  TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String formatBirthDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

String describeAge(Age age) {
  if (age.years < 2) return '${age.months.toStringAsFixed(1)} meses';

  final years = age.years.floor();
  final months = (age.months - years * 12).round();

  return months == 0 ? '$years años' : '$years años $months meses';
}
