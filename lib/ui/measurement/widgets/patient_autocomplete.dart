import 'package:material_ui/material_ui.dart';
import 'package:growthmd/domain/models/patient.dart';
import 'package:growthmd/ui/measurement/view_models/patient_viewmodel.dart';
import 'package:growthmd/ui/measurement/widgets/patient_demographics_fields.dart';
import 'package:provider/provider.dart';

// ToDo: add a debounce for onValueChange()
class PatientAutocomplete extends StatefulWidget {
  const PatientAutocomplete({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.keyboardType,
    this.textInputAction,
    this.onValueChanged,
    this.onSelected,
    this.hintText = 'Buscar Paciente...',
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onValueChanged;
  final ValueChanged<Patient>? onSelected;
  final String? hintText;

  @override
  State<PatientAutocomplete> createState() => _PatientAutocompleteState();
}

class _PatientAutocompleteState extends State<PatientAutocomplete> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PatientViewModel>().loadPatients();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PatientViewModel>(
      builder: (context, viewModel, _) {
        if (viewModel.isLoading && viewModel.patients.isEmpty) {
          return const SizedBox(
            height: 42,
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        if (viewModel.error != null && viewModel.patients.isEmpty) {
          return const SizedBox(
            height: 42,
            child: Center(child: Text('Unable to load patients')),
          );
        }

        return _buildAutocomplete(viewModel.patients);
      },
    );
  }

  Widget _buildAutocomplete(List<Patient> patients) {
    return SizedBox(
      height: 42,
      child: Autocomplete<Patient>(
        optionsBuilder: (TextEditingValue value) {
          return context.read<PatientViewModel>().search(value.text);
        },
        displayStringForOption: (patient) => patient.fullName,
        onSelected: widget.onSelected,
        textEditingController: widget.controller,
        focusNode: widget.focusNode,
        fieldViewBuilder:
            (context, textEditingController, fieldFocusNode, onFieldSubmitted) {
              return TextField(
                controller: textEditingController,
                focusNode: fieldFocusNode,
                keyboardType: widget.keyboardType,
                textInputAction: widget.textInputAction,
                onChanged: widget.onValueChanged,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF101820),
                ),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  hintStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.normal,
                    color: Color(0xFF9AA8B5),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFFAFBFC),
                  contentPadding: const EdgeInsets.all(10),
                  suffixIcon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF206B7B),
                  ),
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
                    borderSide: const BorderSide(
                      color: Color(0xFF206B7B),
                      width: 1.5,
                    ),
                  ),
                ),
              );
            },

        optionsViewBuilder: (context, onSelected, options) {
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 250),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final patient = options.elementAt(index);

                    return ListTile(
                      dense: true,
                      title: Text(
                        patient.fullName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${patient.sex == Sex.female ? 'Femenino' : 'Masculino'}'
                        ' · Nac: ${formatBirthDate(patient.birthDate)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF71808C),
                        ),
                      ),
                      onTap: () => onSelected(patient),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
