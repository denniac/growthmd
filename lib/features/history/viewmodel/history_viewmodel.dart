import 'dart:ui';

import 'package:growthmd/features/consultation/domain/consultation.dart';
import 'package:growthmd/features/consultation/application/consultation_repository.dart';
import 'package:growthmd/features/history/view/widgets/recent_consultation_card.dart';
import 'package:intl/intl.dart';

class StatusUIModel {
  final String label;
  final Color color;

  const StatusUIModel({required this.label, required this.color});

  factory StatusUIModel.fromStatus(PatientConsultationStatus status) {
    switch (status) {
      case PatientConsultationStatus.normal:
        return StatusUIModel(
          label: 'NORMAL',
          color: const Color(0xFF10B981),
        ); // Verde
      case PatientConsultationStatus.supervise:
        return StatusUIModel(
          label: 'VIGILAR',
          color: const Color(0xFFF59E0B),
        ); // Amarillo
      case PatientConsultationStatus.alert:
        return StatusUIModel(
          label: 'ALERTA',
          color: const Color(0xFFE11D48),
        ); // Rojo
    }
  }
}

class HistoryViewModel {
  final ConsultationRepository consultationService;

  HistoryViewModel({required this.consultationService});

  Future<List<RecentConsultationCard>> getRecentConsultations() async {
    final consultations = await consultationService.getRecentConsultations(10);

    return consultations.map((consultation) {
      return RecentConsultationCard(
        pacientName: consultation.patient.fullName,
        consultationDate: DateFormat(
          'yyyy-MM-dd HH:mm',
        ).format(consultation.consultationDate),
        age: consultation.age,
        weight: consultation.weight,
        sex: consultation.patient.sex,
        status: StatusUIModel.fromStatus(consultation.status),
      );
    }).toList();
  }
}
