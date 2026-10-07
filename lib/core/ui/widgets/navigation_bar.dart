import 'package:flutter/material.dart';
import 'package:growthmd/features/history/presentation/view/history_page.dart';
import 'package:growthmd/features/measurement/presentation/view/measurement_page.dart';
import 'package:growthmd/features/measurement/presentation/view/results_page.dart';

/// Bottom-navigation shell.
///
/// The three destinations are kept alive in an [IndexedStack] so switching tabs
/// preserves scroll position, typed input and the loaded consultation list.
/// The pages share state through the session view models, so this widget only
/// owns the selected index.
class NavigationView extends StatefulWidget {
  const NavigationView({super.key});

  @override
  State<NavigationView> createState() => _NavigationViewState();
}

class _NavigationViewState extends State<NavigationView> {
  static const _measurements = 0;
  static const _results = 1;

  int _currentPageIndex = _measurements;

  void _onDestinationSelected(int index) {
    setState(() => _currentPageIndex = index);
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
          onDestinationSelected: _onDestinationSelected,
          indicatorColor: Colors.transparent, // Keeps capsule invisible
          selectedIndex: _currentPageIndex,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.add),
              label: 'MEDIR',
              tooltip: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.radio_button_checked),
              label: 'RESULTADOS',
              tooltip: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu),
              label: 'HISTORIAL',
              tooltip: '',
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentPageIndex,
        children: [
          MeasurementPage(onCalculate: () => _onDestinationSelected(_results)),
          ResultsPage(
            onNewMeasurement: () => _onDestinationSelected(_measurements),
          ),
          const HistoryPage(),
        ],
      ),
    );
  }
}
