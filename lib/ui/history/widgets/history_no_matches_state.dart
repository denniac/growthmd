import 'package:growthmd/ui/core/widgets/empty_state_sliver.dart';
import 'package:material_ui/material_ui.dart';

/// Feedback state shown when the history has records but none match the query.
class HistoryNoMatchesState extends StatelessWidget {
  const HistoryNoMatchesState({
    super.key,
    required this.query,
    required this.onClearFilter,
  });

  final String query;
  final VoidCallback onClearFilter;

  @override
  Widget build(BuildContext context) {
    return EmptyStateSliver(
      icon: Icons.search_off_rounded,
      title: 'No se encontraron mediciones.',
      message: 'No hay mediciones registradas para "${query.trim()}".',
      action: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: TextButton(
          onPressed: onClearFilter,
          child: const Text(
            'Limpiar filtro',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
