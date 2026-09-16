import 'package:flutter/material.dart';
import 'package:growthmd/features/history/viewmodel/history_viewmodel.dart';

class StatusBadge extends StatelessWidget {
  final StatusUIModel status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2), // Fondo rojo claro
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: status.color,
          fontSize: 11.0,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
