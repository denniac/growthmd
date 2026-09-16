import 'package:flutter/material.dart';
import 'package:growthmd/core/ui/widgets/status_badge.dart';
import 'package:growthmd/features/history/view/widgets/consultation_card_details.dart';
import 'package:growthmd/core/ui/widgets/sex_icon.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/features/history/viewmodel/history_viewmodel.dart';

class RecentConsultationCard extends StatelessWidget {
  final String pacientName;
  final String consultationDate;
  final String age;
  final String weight;
  final Sex sex;
  final StatusUIModel status;

  const RecentConsultationCard({
    super.key,
    required this.pacientName,
    required this.consultationDate,
    required this.age,
    required this.weight,
    required this.sex,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          14.0,
        ), // Bordes redondeados del contenedor principal
        boxShadow: [],
        border: Border.all(
          color: const Color.fromRGBO(
            226,
            232,
            237,
            1,
          ), // Gris claro para el borde
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SexIcon(sex: sex),
          const SizedBox(width: 16.0),
          ConsultationCardDetails(
            pacientName: pacientName,
            consultationDate: consultationDate,
            age: age,
            weight: weight,
          ),
          StatusBadge(status: status),
        ],
      ),
    );
  }
}
