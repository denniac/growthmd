import 'package:flutter/material.dart';
import 'package:growthmd/features/history/view/widgets/recent_consultation_card.dart';

class RecentConsultationCardList extends StatelessWidget {
  final List<RecentConsultationCard> consultations;

  const RecentConsultationCardList({super.key, required this.consultations});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      sliver: SliverList(
        delegate: SliverChildListDelegate(
          consultations
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: item,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
