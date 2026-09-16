import 'package:flutter/material.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';

import 'package:growthmd/features/measurement/presentation/view/widgets/growth_measurements.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_selection_layout.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';

class MeasurementPage extends StatefulWidget {
  const MeasurementPage({super.key, this.onCalculate});

  final void Function(Patient, Measurements)? onCalculate;

  @override
  State<MeasurementPage> createState() => _MeasurementPageState();
}

class _MeasurementPageState extends State<MeasurementPage> {
  SelectedPatient? _selectedPatient;

  void _onCalculate(Measurements measurements) {
    switch (_selectedPatient) {
      case null:
        _showPatientBottomSheet('Paciente Anónimo', measurements);

      case SelectedPatientByName(:final value):
        _showPatientBottomSheet(value, measurements);

      case SelectedPatientByInstance(:final value):
        widget.onCalculate?.call(value, measurements);
    }
  }

  void _showPatientBottomSheet(String patientName, Measurements measurements) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 500),
        reverseDuration: const Duration(microseconds: 250),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: .center,
              mainAxisSize: .min,
              children: [
                const Text(
                  'Patient information',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(patientName, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 12),
                Text(
                  measurements.toString(),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        subtitle: 'Fundación Santa Fé - Pediatría',
        title: 'Percentiles OMS',
        badgeText: '0–24 meses',
        onBadgePressed: () {
          logger.d('Age filter badge tapped!');
        },
      ),

      body: CustomScrollView(
        slivers: [
          PatientSelectionLayout(
            onPatientSelected: (selection) {
              setState(() {
                _selectedPatient = selection;
              });
            },
          ),
          GrowthMeasurements(onCalculate: _onCalculate),
        ],
      ),
    );
  }
}
