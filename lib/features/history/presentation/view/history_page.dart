import 'package:flutter/material.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/history/presentation/view/widgets/history_page_title.dart';
import 'package:growthmd/features/history/presentation/view/widgets/recent_consultation_card_list.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';
import 'package:provider/provider.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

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
      context.read<HistoryViewModel>().loadRecentConsultations();
    });
  }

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
      body: Consumer<HistoryViewModel>(
        builder: (context, viewModel, _) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.error != null) {
            return const Center(child: Text('Error cargando las consultas'));
          }

          if (viewModel.rows.isEmpty) {
            return const Center(child: Text('Todavía no hay consultas.'));
          }

          return CustomScrollView(
            slivers: [
              const HistoryPageTitle(title: 'CONSULTAS RECIENTES'),
              RecentConsultationCardList(rows: viewModel.rows),
            ],
          );
        },
      ),
    );
  }
}
