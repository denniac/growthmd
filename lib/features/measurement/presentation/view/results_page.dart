import 'package:flutter/material.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:logger/logger.dart';

final logger = Logger();

class ResultsPage extends StatelessWidget {
  final Patient? patient;
  final Measurements? measurements;

  const ResultsPage({super.key, this.patient, this.measurements});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        subtitle: 'Fundación Santa Fé - Pediatría',
        title: 'Percentiles OMS',
        badgeText: '0–24 meses',
        onBadgePressed: () {
          logger.d('Age filter badge tapped!');
        },
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Patient: ${patient?.fullName ?? 'No patient selected'}'),
            Text('Weight: ${measurements?.weight ?? '-'} kg'),
            Text('Height: ${measurements?.height ?? '-'} cm'),
            Text(
              'Head circumference: '
              '${measurements?.headCircumference ?? '-'} cm',
            ),
          ],
        ),
      ),
    );
  }
}
