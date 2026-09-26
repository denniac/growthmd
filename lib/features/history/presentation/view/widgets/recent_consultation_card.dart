import 'package:flutter/material.dart';
import 'package:growthmd/core/ui/widgets/sex_icon.dart';
import 'package:growthmd/core/ui/widgets/status_badge.dart';
import 'package:growthmd/features/history/presentation/view/widgets/consultation_card_details.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';

class RecentConsultationCard extends StatelessWidget {
  const RecentConsultationCard({super.key, required this.row});

  final ConsultationRow row;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      decoration: BoxDecoration(
        color: Colors.white,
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
            consultationDate: row.consultationDate,
            age: row.age,
            weight: row.weight,
          ),
          StatusBadge(status: row.status),
        ],
      ),
    );
  }
}
