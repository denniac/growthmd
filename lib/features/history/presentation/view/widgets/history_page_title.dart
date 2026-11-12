import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/widgets/page_title.dart';

class HistoryPageTitle extends StatelessWidget {
  final String title;

  const HistoryPageTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      sliver: SliverToBoxAdapter(child: PageTitle(title: title)),
    );
  }
}
