import 'package:flutter/material.dart';
import 'package:growthmd/core/di/injection.dart';
import 'package:growthmd/features/history/view/history_page.dart';
import 'package:growthmd/features/history/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/presentation/view/measurement_page.dart';
import 'package:growthmd/features/measurement/presentation/view/results_page.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

class NavigationView extends StatefulWidget {
  const NavigationView({super.key});

  @override
  State<NavigationView> createState() => _NavigationViewState();
}

class _NavigationViewState extends State<NavigationView> {
  final _destinations = const <Widget>[
    NavigationDestination(icon: Icon(Icons.add), label: 'MEDIR'),
    NavigationDestination(
      icon: Icon(Icons.radio_button_checked),
      label: 'RESULTADOS',
    ),
    NavigationDestination(icon: Icon(Icons.menu), label: 'HISTORIAL'),
  ];

  int currentPageIndex = 0;
  Patient? patient;
  Measurements? measurements;

  void _navigateTo(int index, {Patient? patient, Measurements? measurements}) {
    setState(() {
      currentPageIndex = index;
      this.patient = patient;
      this.measurements = measurements;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = Theme.of(context).colorScheme.primary;
    const inactiveColor = Color(0xFF94A3B8);

    return Scaffold(
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          // 1. Changes the icon color dynamically based on state
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return IconThemeData(color: activeColor);
            }
            return const IconThemeData(color: inactiveColor);
          }),
          // 2. Changes the label text color dynamically based on state
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return TextStyle(
                color: activeColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              );
            }
            return const TextStyle(
              color: inactiveColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            );
          }),
        ),
        child: NavigationBar(
          onDestinationSelected: _navigateTo,
          indicatorColor: Colors.transparent, // Keeps capsule invisible
          selectedIndex: currentPageIndex,
          destinations: _destinations,
        ),
      ),
      body: <Widget>[
        MeasurementPage(
          onCalculate: (patient, measurements) {
            _navigateTo(
              1,
              patient: patient,
              measurements: measurements,
            ); // Navigate to the Results page
          },
        ),
        ResultsPage(patient: patient, measurements: measurements),
        HistoryPage(viewModel: getIt<HistoryViewModel>()),
      ][currentPageIndex],
    );
  }
}
