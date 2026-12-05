import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/theme/android_theme.dart';

class ConsultationCardDetails extends StatelessWidget {
  final String pacientName;
  final String consultationDate;
  final String age;
  final String weight;

  const ConsultationCardDetails({
    super.key,
    required this.pacientName,
    required this.consultationDate,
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
            pacientName,
            style: const TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.bold,
              color: Color.fromRGBO(15, 35, 54, 1), // Azul oscuro/grisáceo
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            '$age · $consultationDate',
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
