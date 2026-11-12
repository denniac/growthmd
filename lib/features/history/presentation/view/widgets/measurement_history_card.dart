import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/widgets/sex_icon.dart';
import 'package:growthmd/features/history/presentation/models/measurement_history_row.dart';
import 'package:growthmd/features/history/presentation/view/widgets/consultation_card_details.dart';
import 'package:growthmd/features/history/presentation/view/widgets/measurement_status_badge.dart';

/// One saved round in the history list, tappable to open its result.
class MeasurementHistoryCard extends StatelessWidget {
  const MeasurementHistoryCard({
    super.key,
    required this.row,
    required this.onTap,
  });

  final MeasurementHistoryRow row;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14.0),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: const Color.fromRGBO(226, 232, 237, 1),
              width: 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SexIcon(sex: row.sex),
              const SizedBox(width: 16.0),
              ConsultationCardDetails(
                pacientName: row.patientName,
                consultationDate: row.dateLabel,
                age: row.ageLabel,
                weight: row.summary,
              ),
              MeasurementStatusBadge(status: row.status),
            ],
          ),
        ),
      ),
    );
  }
}
