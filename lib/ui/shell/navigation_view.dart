import 'dart:async';

import 'package:growthmd/core/ui/widgets/custom_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/history/presentation/view/history_page.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/view/measurement_page.dart';
import 'package:growthmd/features/measurement/presentation/view/results_page.dart';
import 'package:provider/provider.dart';

/// Bottom-navigation shell.
///
/// Owns the single shared [CustomScaffold] (app bar, full-screen profile
/// drawer, and bottom navigation bar). The three destinations are kept alive in
/// an [IndexedStack] so switching tabs preserves scroll position, typed input
/// and the loaded consultation list. The pages share state through the session
/// view models, so this widget only owns the selected index.
class NavigationView extends StatefulWidget {
  const NavigationView({super.key});

  @override
  State<NavigationView> createState() => _NavigationViewState();
}

class _NavigationViewState extends State<NavigationView> {
  static const _measurements = 0;
  static const _results = 1;
  static const _history = 2;

  int _currentPageIndex = _measurements;

  void _onDestinationSelected(int index) {
    FocusManager.instance.primaryFocus?.unfocus();

    // The history is read from the store, so a round saved since the last visit
    // has to be picked up when the tab is opened again.
    if (index == _history) {
      unawaited(context.read<HistoryViewModel>().loadMeasurements(force: true));
    }

    setState(() => _currentPageIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = Theme.of(context).colorScheme.primary;
    const inactiveColor = Color.fromARGB(255, 73, 81, 92);

    return CustomScaffold(
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          indicatorColor: activeColor.withValues(alpha: 0.14),

          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return IconThemeData(color: activeColor);
            }
            return const IconThemeData(color: inactiveColor);
          }),

          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return TextStyle(
                color: activeColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              );
            }
            return const TextStyle(
              color: inactiveColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            );
          }),
        ),
        child: NavigationBar(
          onDestinationSelected: _onDestinationSelected,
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
          HistoryPage(
            onOpenResult: () => _onDestinationSelected(_results),
            onNewMeasurement: () => _onDestinationSelected(_measurements),
          ),
        ],
      ),
    );
  }
}
