import 'package:flutter/material.dart';
import 'package:growthmd/features/history/presentation/view/widgets/recent_consultation_card.dart';
import 'package:growthmd/features/history/presentation/viewmodel/history_viewmodel.dart';

class RecentConsultationCardList extends StatelessWidget {
  const RecentConsultationCardList({super.key, required this.rows});

  final List<ConsultationRow> rows;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      sliver: SliverList(
        delegate: SliverChildListDelegate(
          rows
              .map(
                (row) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: RecentConsultationCard(row: row),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
