import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_measurements.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_profile_sheet.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/patient_selection_layout.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/patient/presentation/viewmodel/patient_viewmodel.dart';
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
        badgeText: '0–60 meses',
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

    // A free-text name that was never matched to a stored patient has no age
    // and no sex, and the WHO standards need both, so they are asked for
    // before any percentile can be computed.
    if (viewModel.requiresProfile) {
      _confirmProfile(context);
      return;
    }

    _calculatePercentiles(context);
  }

  /// Asks for the NUIP and demographics of a patient outside the roster, then
  /// runs the calculation with them.
  Future<void> _confirmProfile(BuildContext context) async {
    final viewModel = context.read<MeasurementViewModel>();

    final captured =
        await showModalBottomSheet<({PatientProfile profile, String nuip})>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          sheetAnimationStyle: AnimationStyle(
            duration: const Duration(milliseconds: 500),
            reverseDuration: const Duration(milliseconds: 250),
          ),
          builder: (context) => PatientProfileSheet(
            patientLabel: viewModel.patientLabel ?? 'Paciente Anónimo',
          ),
        );

    if (captured == null) return;

    viewModel.captureProfile(captured.profile, nuip: captured.nuip);

    if (context.mounted) _calculatePercentiles(context);
  }

  /// Runs the WHO calculation and navigates to the results only when it
  /// produced percentiles, so a failure never leaves the professional looking
  /// at results that were not computed from what they just measured.
  Future<void> _calculatePercentiles(BuildContext context) async {
    final viewModel = context.read<MeasurementViewModel>();

    final calculation = await viewModel.calculatePercentiles();

    if (!context.mounted) return;

    switch (calculation) {
      case GrowthCalculationSuccess():
        // A patient typed into the autocomplete is registered on their first
        // round, so the roster has to offer them from now on.
        await context.read<PatientViewModel>().loadPatients(force: true);

        if (!context.mounted) return;

        if (viewModel.persistenceError case final error?) {
          _showError(context, error);
        }

        onCalculate?.call();
      case GrowthCalculationFailure(:final message):
        _showError(context, message);
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}
