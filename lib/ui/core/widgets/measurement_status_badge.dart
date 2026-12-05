import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';

/// The state of a saved round, in the same palette the result cards use.
///
/// The history is the list a professional scans before opening anything, so its
/// badge has to speak the same language as the cards inside: the state colour is
/// read from `GrowthStatusVisuals` rather than picked again here.
class MeasurementStatusBadge extends StatelessWidget {
  const MeasurementStatusBadge({super.key, required this.status});

  final GrowthStatus status;

  String get _label => switch (status) {
    GrowthStatus.normal => 'NORMAL',
    GrowthStatus.watch => 'VIGILAR',
    GrowthStatus.alert => 'ALERTA',
  };

  @override
  Widget build(BuildContext context) {
    final color = status.color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: status.interpretationColor,
          fontSize: 11.0,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
