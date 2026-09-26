import 'package:flutter/material.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:provider/provider.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});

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
      body: Consumer<MeasurementViewModel>(
        builder: (context, viewModel, _) {
          final measurements = viewModel.measurements;

          // Reachable by tapping the tab before anything was calculated, so it
          // needs to say so rather than render a blank page.
          if (measurements == null) {
            return const _EmptyResults();
          }

          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Patient: ${viewModel.patient?.fullName ?? 'Paciente Anónimo'}',
                ),
                Text('Weight: ${measurements.weight} kg'),
                Text('Height: ${measurements.height} cm'),
                Text(
                  'Head circumference: '
                  '${measurements.headCircumference ?? '-'} cm',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insights_outlined, size: 40),
            SizedBox(height: 12),
            Text(
              'Aún no hay resultados.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 6),
            Text(
              'Registra las mediciones en la pestaña MEDIR para calcular los '
              'percentiles.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
