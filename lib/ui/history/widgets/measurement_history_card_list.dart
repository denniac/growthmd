import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/history/presentation/models/measurement_history_row.dart';
import 'package:growthmd/features/history/presentation/view/widgets/measurement_history_card.dart';

class MeasurementHistoryCardList extends StatelessWidget {
  const MeasurementHistoryCardList({
    super.key,
    required this.rows,
    required this.onOpen,
  });

  final List<MeasurementHistoryRow> rows;

  final ValueChanged<MeasurementHistoryRow> onOpen;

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
                  child: MeasurementHistoryCard(
                    row: row,
                    onTap: () => onOpen(row),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
