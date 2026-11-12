import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/history/presentation/models/measurement_history_row.dart';
import 'package:growthmd/features/history/presentation/view/widgets/history_page_title.dart';
import 'package:growthmd/features/history/presentation/view/widgets/measurement_history_card_list.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:provider/provider.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, this.onOpenResult});

  /// Navigation intent only: opening a saved round restores it in the session
  /// state and the shell decides that RESULTADOS is the tab to show.
  final VoidCallback? onOpenResult;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  @override
  void initState() {
    super.initState();
    // Deferred to the first frame: notifyListeners during initState would
    // notify the provider while it is still building this subtree.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HistoryViewModel>().loadMeasurements();
    });
  }

  Future<void> _open(MeasurementHistoryRow row) async {
    await context.read<MeasurementViewModel>().openRecord(
      patient: row.patient,
      record: row.record,
    );

    if (!mounted) return;

    widget.onOpenResult?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        subtitle: 'Fundación Santa Fé - Pediatría',
        title: 'Percentiles OMS',
        badgeText: '0–60 meses',
        onBadgePressed: () {
          logger.d('Age filter badge tapped!');
        },
      ),
      body: Consumer<HistoryViewModel>(
        builder: (context, viewModel, _) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.error != null) {
            return const Center(child: Text('Error cargando el historial'));
          }

          if (viewModel.rows.isEmpty) {
            return const Center(child: Text('Todavía no hay mediciones.'));
          }

          return CustomScrollView(
            slivers: [
              const HistoryPageTitle(title: 'MEDICIONES RECIENTES'),
              MeasurementHistoryCardList(rows: viewModel.rows, onOpen: _open),
            ],
          );
        },
      ),
    );
  }
}
