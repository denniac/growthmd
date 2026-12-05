import 'package:growthmd/core/ui/widgets/custom_scaffold.dart';
import 'package:growthmd/features/history/presentation/models/measurement_history_row.dart';
import 'package:growthmd/features/history/presentation/view/widgets/history_empty_state.dart';
import 'package:growthmd/features/history/presentation/view/widgets/history_no_matches_state.dart';
import 'package:growthmd/features/history/presentation/view/widgets/history_page_title.dart';
import 'package:growthmd/features/history/presentation/view/widgets/history_search_field.dart';
import 'package:growthmd/features/history/presentation/view/widgets/measurement_history_card_list.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, this.onOpenResult, this.onNewMeasurement});

  /// Navigation intent only: opening a saved round restores it in the session
  /// state and the shell decides that RESULTADOS is the tab to show.
  final VoidCallback? onOpenResult;

  /// Navigation intent only: tapping `Nueva medición` from the empty state
  /// resets the session round and hands the tab change back to the shell.
  final VoidCallback? onNewMeasurement;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<HistoryViewModel>().searchQuery;
    // Deferred to the first frame: notifyListeners during initState would
    // notify the provider while it is still building this subtree.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HistoryViewModel>().loadMeasurements();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _open(MeasurementHistoryRow row) async {
    await context.read<MeasurementViewModel>().openRecord(
      patient: row.patient,
      record: row.record,
    );

    if (!mounted) return;

    widget.onOpenResult?.call();
  }

  void _startNewMeasurement() {
    context.read<MeasurementViewModel>().startNewMeasurement();
    widget.onNewMeasurement?.call();
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<HistoryViewModel>().clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      body: Consumer<HistoryViewModel>(
        builder: (context, viewModel, _) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.error != null) {
            return const Center(child: Text('Error cargando el historial'));
          }

          if (viewModel.rows.isEmpty) {
            return CustomScrollView(
              slivers: [
                HistoryEmptyState(onNewMeasurement: _startNewMeasurement),
              ],
            );
          }

          final visibleRows = viewModel.filteredRows;

          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              const HistoryPageTitle(title: 'MEDICIONES RECIENTES'),
              HistorySearchField(
                controller: _searchController,
                hasQuery: viewModel.searchQuery.isNotEmpty,
                onChanged: viewModel.setSearchQuery,
                onClear: _clearSearch,
              ),
              if (visibleRows.isEmpty)
                HistoryNoMatchesState(
                  query: viewModel.searchQuery,
                  onClearFilter: _clearSearch,
                )
              else
                MeasurementHistoryCardList(rows: visibleRows, onOpen: _open),
            ],
          );
        },
      ),
    );
  }
}
