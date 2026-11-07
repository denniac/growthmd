import 'package:flutter/material.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/results_patient_header.dart';
import 'package:growthmd/features/measurement/presentation/view/growth_chart_section.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/new_measurement_button.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/z_score_reference_card.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:provider/provider.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key, this.onNewMeasurement});

  /// Navigation intent only: on `Nueva medición` the results page clears the
  /// round in the session state and hands the tab change back to the shell.
  final VoidCallback? onNewMeasurement;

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
      return Scaffold(
        appBar: CustomAppBar(
          subtitle: 'Fundación Santa Fé - Pediatría',
          title: 'Percentiles OMS',
          badgeText: '0–60 meses',
          onBadgePressed: () {
            logger.d('Age filter badge tapped!');
          },
        ),
        body: Consumer<MeasurementViewModel>(
          builder: (context, viewModel, _) {
            return CustomScrollView(
              slivers: [
                _EmptyResults(
                  onTapForNewMeasurement: () {
                    viewModel.startNewMeasurement();
                    onNewMeasurement?.call();
                  },
                ),
              ],
            );
          },
        ),
      );
    }

    // One card per indicator the round produced, in the clinical reading order,
    // laid out in a single row. The row is built from the collection, so an
    // indicator that stops being computed leaves the row on its own.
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
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  sliver: SliverToBoxAdapter(
                    child: SizedBox(
                      // The height is what lets the row stretch every card to
                      // the same height, and it is the card's own constant rather
                      // than a second number here.
                      height: GrowthResultCard.height,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            if (i > 0)
                              const SizedBox(width: GrowthResultCard.gap),

                            // Expanded, not a fixed width: the cards take the
                            // whole width the page gives them and share it, so
                            // the row reads as one band of equal cards whatever
                            // the surface is.
                            Expanded(
                              child: GrowthResultCard(
                                key: ValueKey(cards[i].indicator),
                                result: cards[i],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  sliver: SliverToBoxAdapter(
                    child: SizedBox(
                      height: 360,
                      child: GrowthChartSection(
                        result: result,
                        trajectory: viewModel.trajectory,
                      ),
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const ZScoreReferenceCard(),

                        const SizedBox(height: 12),

                        // The 20 on each side are the page's; the button's 4
                        // inset is the one the reference asks for.
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: NewMeasurementButton(
                            onPressed: () {
                              viewModel.startNewMeasurement();
                              onNewMeasurement?.call();
                            },
                          ),
                        ),
                      ],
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
  const _EmptyResults({required this.onTapForNewMeasurement});

  final VoidCallback onTapForNewMeasurement;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insights_outlined, size: 40),
            const SizedBox(height: 12),
            const Text(
              'Aún no hay resultados.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text(
              'Registra las mediciones en la pestaña MEDIR para calcular los '
              'percentiles.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
              child: NewMeasurementButton(onPressed: onTapForNewMeasurement),
            ),
          ],
        ),
      ),
    );
  }
}
