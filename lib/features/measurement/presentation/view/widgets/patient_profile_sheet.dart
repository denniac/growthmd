import 'package:flutter/material.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/calculate_button.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Collects the birth date and the sex of a patient who is not in the roster.
///
/// The WHO standards are published per sex and per month, so these two values
/// are all that is missing to score a measurement: the professional is not
/// asked for them when the patient comes from the roster, where they are
/// already known.
///
/// The age is never typed. A hand-entered age is rounded to whatever precision
/// the professional remembers, and the WHO tables move by month, so a rounded
/// input scores the child against the wrong reference band. The birth date is
/// captured instead and the age is derived from it.
///
/// Pops with the collected [PatientProfile], or with nothing when dismissed.
class PatientProfileSheet extends StatefulWidget {
  const PatientProfileSheet({super.key, required this.patientLabel});

  /// The free-text name that was typed into the patient autocomplete, so the
  /// professional can see which patient is being asked about.
  final String patientLabel;

  @override
  State<PatientProfileSheet> createState() => _PatientProfileSheetState();
}

class _PatientProfileSheetState extends State<PatientProfileSheet> {
  /// Starts unselected on purpose: guessing the sex would silently produce a
  /// percentile from the wrong reference.
  Sex? _sex;

  DateTime? _birthDate;

  String? _error;

  /// The age the chosen birth date resolves to, shown so the professional can
  /// review exactly what the percentile will be computed at.
  Age? get _derivedAge {
    final birthDate = _birthDate;
    if (birthDate == null) return null;

    return Age.fromDates(birthDate: birthDate, measurementDate: DateTime.now());
  }

  Future<void> _pickBirthDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

    // Bounded to the published coverage, so a birth date that would place the
    // child outside 0-60 months cannot be selected at all.
    final firstDate = DateTime(
      today.year,
      today.month - PatientProfile.maxMonths.toInt(),
      today.day,
    );

    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? today,
      firstDate: firstDate,
      lastDate: today,
      helpText: 'Fecha de nacimiento',
    );

    if (picked == null || !mounted) return;

    setState(() {
      _birthDate = DateUtils.dateOnly(picked);
      _error = null;
    });
  }

  void _submit() {
    final birthDate = _birthDate;

    if (birthDate == null) {
      setState(() => _error = 'Selecciona la fecha de nacimiento.');
      return;
    }

    final sex = _sex;

    if (sex == null) {
      setState(() => _error = 'Selecciona el sexo del paciente.');
      return;
    }

    Navigator.of(context).pop(
      PatientProfile.fromBirthDate(
        sex: sex,
        birthDate: birthDate,
        measurementDate: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final derivedAge = _derivedAge;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Datos del paciente',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),

              const SizedBox(height: 4),

              Text(
                widget.patientLabel,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF206B7B),
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Este paciente no está registrado. Ingresa su fecha de '
                'nacimiento y su sexo para calcular los percentiles OMS.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),

              const SizedBox(height: 20),

              _BirthDateField(
                birthDate: _birthDate,
                derivedAge: derivedAge,
                onTap: _pickBirthDate,
              ),

              const SizedBox(height: 12),

              _SexSelector(
                sex: _sex,
                onChanged: (sex) => setState(() {
                  _sex = sex;
                  _error = null;
                }),
              ),

              if (_error case final error?) ...[
                const SizedBox(height: 12),

                Text(
                  error,
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],

              const SizedBox(height: 20),

              CalculateButton(onPressed: _submit),

              const SizedBox(height: 8),

              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Read-only birth date field: the date is picked from a calendar bounded to the
/// WHO coverage, and the age next to it is derived from that date and cannot be
/// edited.
class _BirthDateField extends StatelessWidget {
  const _BirthDateField({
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
          birthDate == null ? 'Selecciona la fecha' : _formatDate(birthDate),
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
                _describe(age),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF206B7B),
                ),
              ),
      ),
    );
  }

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  static String _describe(Age age) {
    if (age.years < 2) return '${age.months.toStringAsFixed(1)} meses';

    final years = age.years.floor();
    final months = (age.months - years * 12).round();

    return months == 0 ? '$years años' : '$years años $months meses';
  }
}

/// The sex cannot be guessed, so the control starts with nothing selected and
/// blocks the submission until it is.
class _SexSelector extends StatelessWidget {
  const _SexSelector({required this.sex, required this.onChanged});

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
