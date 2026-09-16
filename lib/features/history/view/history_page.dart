import 'package:flutter/material.dart';
import 'package:growthmd/features/history/view/widgets/recent_consultation_card.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/history/view/widgets/history_page_title.dart';
import 'package:growthmd/features/history/view/widgets/recent_consultation_card_list.dart';
import 'package:growthmd/features/history/viewmodel/history_viewmodel.dart';
import 'package:logger/logger.dart';

final logger = Logger();

class HistoryPage extends StatelessWidget {
  final HistoryViewModel viewModel;

  const HistoryPage({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Mantenemos el AppBar fijo aquí si es un PreferredSizeWidget estándar.
      // Si quieres que el AppBar también haga scroll hacia arriba, avísame.
      appBar: CustomAppBar(
        subtitle: 'Fundación Santa Fé - Pediatría',
        title: 'Percentiles OMS',
        badgeText: '0–24 meses',
        onBadgePressed: () {
          logger.d('Age filter badge tapped!');
        },
      ),
      body: FutureBuilder<List<RecentConsultationCard>>(
        future: viewModel.getRecentConsultations(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error cargando las consultas'));
          }

          final consultations = snapshot.data ?? [];

          return CustomScrollView(
            slivers: [
              const HistoryPageTitle(title: 'CONSULTAS RECIENTES'),
              RecentConsultationCardList(consultations: consultations),
            ],
          );
        },
      ),
    );
  }
}
