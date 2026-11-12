import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

class SexIcon extends StatelessWidget {
  final Sex sex;

  const SexIcon({super.key, required this.sex});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: sex == Sex.female
            ? Color.fromRGBO(252, 231, 243, 1)
            : Color.fromRGBO(224, 242, 254, 1),
        borderRadius: BorderRadius.circular(12.0),
        backgroundBlendMode: BlendMode.srcOver,
      ),
      child: Icon(
        sex == Sex.female ? Icons.female : Icons.male,
        color: Colors.black,
        size: 20,
      ),
    );
  }
}
