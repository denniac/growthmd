import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/widgets/custom_app_bar.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';

class ResultsPatientHeader extends StatelessWidget {
  const ResultsPatientHeader({super.key, required this.header});

  final ResultsPatientHeaderPresentation header;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.primary,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 15),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: CustomAppBar.badgeFillColor,
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              header.patientName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${header.sexLabel} · ${header.ageLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFD4E5E9),
                fontSize: 10,
                fontWeight: FontWeight.w400,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
