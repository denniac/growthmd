import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/calculate_button.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_demographics_fields.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Registers a patient who is not in the roster yet.
///
/// The age is derived from the birth date and never typed, and the sex is never
/// defaulted. Pops with a [PatientDraft], or with nothing when dismissed.
class PatientCreateSheet extends StatefulWidget {
  const PatientCreateSheet({super.key});

  @override
  State<PatientCreateSheet> createState() => _PatientCreateSheetState();
}

class _PatientCreateSheetState extends State<PatientCreateSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _nuipController = TextEditingController();

  Sex? _sex;

  DateTime? _birthDate;

  String? _error;

  Age? get _derivedAge {
    final birthDate = _birthDate;
    if (birthDate == null) return null;

    return Age.fromDates(birthDate: birthDate, measurementDate: DateTime.now());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nuipController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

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
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      setState(() => _error = 'Ingresa el nombre del paciente.');
      return;
    }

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

    Navigator.of(context).pop(
      PatientDraft(fullName: name, nuip: nuip, birthDate: birthDate, sex: sex),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                'Nuevo paciente',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),

              const SizedBox(height: 4),

              const Text(
                'Registra al paciente para que sus mediciones queden en el '
                'historial.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),

              const SizedBox(height: 20),

              TextField(
                controller: _nameController,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF101820),
                ),
                decoration: InputDecoration(
                  labelText: 'NOMBRE DEL PACIENTE',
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
                    borderSide: const BorderSide(
                      color: Color(0xFF206B7B),
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              NuipField(controller: _nuipController),

              const SizedBox(height: 12),

              BirthDateField(
                birthDate: _birthDate,
                derivedAge: _derivedAge,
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

              CalculateButton(
                onPressed: _submit,
                label: 'Registrar paciente →',
              ),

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
