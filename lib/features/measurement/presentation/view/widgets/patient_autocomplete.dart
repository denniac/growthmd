import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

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
  final PatientRepository _service = GetIt.instance<PatientRepository>();

  late Future<List<Patient>> _patientsFuture;

  @override
  void initState() {
    super.initState();
    _patientsFuture = _service.getPatients();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Patient>>(
      future: _patientsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoading();
        }

        if (snapshot.hasError) {
          return _buildError();
        }

        final patients = snapshot.data ?? [];

        return _buildAutocomplete(patients);
      },
    );
  }

  Widget _buildLoading() {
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

  Widget _buildError() {
    return const SizedBox(
      height: 42,
      child: Center(child: Text('Unable to load patients')),
    );
  }

  Widget _buildAutocomplete(List<Patient> patients) {
    return SizedBox(
      height: 42,
      child: Autocomplete<Patient>(
        optionsBuilder: (TextEditingValue value) {
          final query = value.text.trim().toLowerCase();

          if (query.isEmpty) {
            return patients;
          }

          return patients.where(
            (patient) =>
                patient.fullName.toLowerCase().contains(query) ||
                patient.id.toString().contains(query),
          );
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
                        '${patient.idType.name.toUpperCase()}: ${patient.id}',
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
