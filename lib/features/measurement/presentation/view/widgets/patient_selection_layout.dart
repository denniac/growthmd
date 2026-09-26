import 'package:flutter/material.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_autocomplete.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:provider/provider.dart';

class PatientSelectionLayout extends StatefulWidget {
  const PatientSelectionLayout({super.key});

  @override
  State<PatientSelectionLayout> createState() => _PatientSelectionLayoutState();
}

class _PatientSelectionLayoutState extends State<PatientSelectionLayout> {
  late final TextEditingController _patientController;
  late final FocusNode _patientFocusNode;

  @override
  void initState() {
    super.initState();

    _patientController = TextEditingController();

    _patientFocusNode = FocusNode();

    _setupFocusNode(_patientFocusNode, _patientController);
  }

  @override
  void dispose() {
    _patientController.dispose();
    _patientFocusNode.dispose();
    super.dispose();
  }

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
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE1E7EC)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'NOMBRE DEL PACIENTE',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          color: Color.fromRGBO(100, 116, 139, 1),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: PatientAutocomplete(
                          controller: _patientController,
                          focusNode: _patientFocusNode,
                          keyboardType: TextInputType.name,
                          onValueChanged: (patientName) {
                            if (patientName.trim().isEmpty) {
                              context
                                  .read<MeasurementViewModel>()
                                  .clearPatient();
                              return;
                            }

                            context.read<MeasurementViewModel>().selectPatient(
                              SelectedPatientByName(patientName),
                            );
                          },
                          onSelected: (patient) {
                            context.read<MeasurementViewModel>().selectPatient(
                              SelectedPatientByInstance(patient),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
