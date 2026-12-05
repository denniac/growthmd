import 'package:material_ui/material_ui.dart';
import 'package:growthmd/ui/core/widgets/page_title.dart';

class HistoryPageTitle extends StatelessWidget {
  final String title;

  const HistoryPageTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 12.0),
      sliver: SliverToBoxAdapter(child: PageTitle(title: title)),
    );
  }
}
