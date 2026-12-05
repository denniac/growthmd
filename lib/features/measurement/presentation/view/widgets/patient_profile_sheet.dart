import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/calculate_button.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_demographics_fields.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Collects the NUIP, birth date and sex of a patient who is not in the roster.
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
/// Pops with the collected profile and NUIP, or with nothing when dismissed.
class PatientProfileSheet extends StatefulWidget {
  const PatientProfileSheet({super.key, required this.patientLabel});

  /// The free-text name that was typed into the patient autocomplete, so the
  /// professional can see which patient is being asked about.
  final String patientLabel;

  @override
  State<PatientProfileSheet> createState() => _PatientProfileSheetState();
}

class _PatientProfileSheetState extends State<PatientProfileSheet> {
  final TextEditingController _nuipController = TextEditingController();

  /// Starts unselected on purpose: guessing the sex would silently produce a
  /// percentile from the wrong reference.
  Sex? _sex;

  DateTime? _birthDate;

  String? _error;

  @override
  void dispose() {
    _nuipController.dispose();
    super.dispose();
  }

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
    final nuip = _nuipController.text.trim();

    if (nuip.isEmpty) {
      setState(() => _error = 'Ingresa el NUIP del paciente.');
      return;
    }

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

    Navigator.of(context).pop((
      profile: PatientProfile.fromBirthDate(
        sex: sex,
        birthDate: birthDate,
        measurementDate: DateTime.now(),
      ),
      nuip: nuip,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final derivedAge = _derivedAge;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                'Este paciente no está registrado. Ingresa su NUIP, fecha '
                'de nacimiento y sexo para calcular los percentiles OMS.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),

              const SizedBox(height: 20),

              NuipField(controller: _nuipController),

              const SizedBox(height: 12),

              BirthDateField(
                birthDate: _birthDate,
                derivedAge: derivedAge,
                onTap: _pickBirthDate,
              ),

              const SizedBox(height: 12),

              SexSelector(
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
