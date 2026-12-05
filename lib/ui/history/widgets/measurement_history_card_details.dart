import 'package:growthmd/ui/core/themes/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class MeasurementHistoryCardDetails extends StatelessWidget {
  final String patientName;
  final String dateLabel;
  final String age;
  final String weight;

  const MeasurementHistoryCardDetails({
    super.key,
    required this.patientName,
    required this.dateLabel,
    required this.age,
    required this.weight,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            patientName,
            style: const TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.bold,
              color: Color.fromRGBO(15, 35, 54, 1), // Azul oscuro/grisáceo
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            '$age · $dateLabel',
            style: const TextStyle(
              fontSize: 11.0,
              color: Color.fromRGBO(100, 116, 139, 1),
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 2.0),
          Text(
            weight,
            style: TextStyle(
              fontSize: 10.0,
              color: primaryColorLight,
              fontWeight: FontWeight.w400,
              fontFamily: 'JetBrains Mono',
            ),
          ),
        ],
      ),
    );
  }
}
