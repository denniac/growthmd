import 'package:growthmd/core/ui/widgets/empty_state_sliver.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/new_measurement_button.dart';
import 'package:material_ui/material_ui.dart';

/// Empty state for the history tab when no measurements have been saved yet.
class HistoryEmptyState extends StatelessWidget {
  const HistoryEmptyState({super.key, required this.onNewMeasurement});

  final VoidCallback onNewMeasurement;

  @override
  Widget build(BuildContext context) {
    return EmptyStateSliver(
      icon: Icons.history_outlined,
      title: 'Todavía no hay mediciones.',
      message:
          'Registra las mediciones en la pestaña MEDIR para guardarlas en '
          'el historial.',
      action: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
        child: NewMeasurementButton(onPressed: onNewMeasurement),
      ),
    );
  }
}
