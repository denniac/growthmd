import 'package:flutter/material.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/results_patient_header.dart';
import 'package:growthmd/features/measurement/presentation/view/growth_chart_section.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:provider/provider.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});

  /// The grey the cards are read against, so the teal band and the white cards
  /// do not meet.
  static const Color _contentBackground = Color(0xFFEEF2F7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ColoredBox(
        color: ResultsPatientHeader.backgroundColorOf(context),
        child: SafeArea(
          bottom: false,
          child: Consumer<MeasurementViewModel>(
            builder: (context, viewModel, _) => _body(viewModel),
          ),
        ),
      ),
    );
  }

  Widget _body(MeasurementViewModel viewModel) {
    final result = viewModel.result;

    // Reachable by tapping the tab before anything was calculated, so it needs
    // to say so rather than render a blank page. There is no header either: the
    // round has no patient, age or coverage to name yet.
    if (result == null) {
      return const ColoredBox(
        color: _contentBackground,
        child: _EmptyResults(),
      );
    }

    // One card per indicator the round produced, in the clinical reading order.
    // The list is built from the collection, so an indicator that stops being
    // computed disappears from the results on its own.
    final cards = GrowthResultPresentation.fromResult(result);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResultsPatientHeader(
          header: ResultsPatientHeaderPresentation.fromResult(
            result: result,
            patientName: viewModel.patientLabel ?? 'Paciente no registrado',
          ),
        ),

        Expanded(
          child: ColoredBox(
            color: _contentBackground,
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  sliver: SliverList.separated(
                    itemCount: cards.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: GrowthResultCard.spacingBelow),
                    itemBuilder: (context, index) => GrowthResultCard(
                      key: ValueKey(cards[index].indicator),
                      result: cards[index],
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    GrowthResultCard.spacingBelow,
                    20,
                    24,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SizedBox(
                      height: 360,
                      child: GrowthChartSection(result: result),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insights_outlined, size: 40),
            SizedBox(height: 12),
            Text(
              'Aún no hay resultados.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 6),
            Text(
              'Registra las mediciones en la pestaña MEDIR para calcular los '
              'percentiles.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
