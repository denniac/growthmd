import 'package:flutter/material.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_measurements.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_selection_layout.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:provider/provider.dart';

class MeasurementPage extends StatelessWidget {
  const MeasurementPage({super.key, this.onCalculate});

  /// Navigation intent only: the measurements themselves live in the session
  /// state, so there is nothing to hand back to the shell.
  final VoidCallback? onCalculate;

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
          const PatientSelectionLayout(),
          GrowthMeasurements(onCalculate: () => _onCalculate(context)),
        ],
      ),
    );
  }

  void _onCalculate(BuildContext context) {
    final viewModel = context.read<MeasurementViewModel>();

    // A free-text name that was never matched to a stored patient has no
    // identity to attach the result to, so it needs confirmation first.
    if (viewModel.patient == null) {
      _showPatientBottomSheet(
        context,
        viewModel.patientLabel ?? 'Paciente Anónimo',
        viewModel.measurements,
      );
      return;
    }

    onCalculate?.call();
  }

  void _showPatientBottomSheet(
    BuildContext context,
    String patientName,
    Measurements? measurements,
  ) {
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
}
