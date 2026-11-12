import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/consultation/domain/consultation.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final PatientConsultationStatus status;

  /// Status colours and labels are a view concern. They used to live in
  /// `HistoryViewModel`, which forced the view model to import `dart:ui` just
  /// to hold a `Color`.
  Color get _color => switch (status) {
    PatientConsultationStatus.normal => const Color(0xFF10B981),
    PatientConsultationStatus.supervise => const Color(0xFFF59E0B),
    PatientConsultationStatus.alert => const Color(0xFFE11D48),
  };

  Color get _backgroundColor => switch (status) {
    PatientConsultationStatus.normal => const Color(0xFFECFDF5),
    PatientConsultationStatus.supervise => const Color(0xFFFFFBEB),
    PatientConsultationStatus.alert => const Color(0xFFFFF1F2),
  };

  String get _label => switch (status) {
    PatientConsultationStatus.normal => 'NORMAL',
    PatientConsultationStatus.supervise => 'VIGILAR',
    PatientConsultationStatus.alert => 'ALERTA',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: _color,
          fontSize: 11.0,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
