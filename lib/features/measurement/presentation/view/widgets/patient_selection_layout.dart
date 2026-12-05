import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_autocomplete.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_create_sheet.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/features/patient/presentation/viewmodel/patient_viewmodel.dart';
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

  Future<void> _createPatient() async {
    final draft = await showModalBottomSheet<PatientDraft>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 500),
        reverseDuration: const Duration(milliseconds: 250),
      ),
      builder: (context) => const PatientCreateSheet(),
    );

    if (draft == null || !mounted) return;

    try {
      final patient = await context.read<PatientViewModel>().createPatient(
        fullName: draft.fullName,
        nuip: draft.nuip,
        birthDate: draft.birthDate,
        sex: draft.sex,
      );

      if (!mounted) return;

      _patientController.text = patient.fullName;
      context.read<MeasurementViewModel>().selectPatient(
        SelectedPatientByInstance(patient),
      );
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to create a patient: $error',
        error: error,
        stackTrace: stackTrace,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo registrar el paciente.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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
                            _patientFocusNode.unfocus();
                          },
                        ),
                      ),
                    ],
                  ),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _createPatient,
                      icon: const Icon(Icons.person_add_alt_1, size: 16),
                      label: const Text('Nuevo paciente'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF206B7B),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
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
