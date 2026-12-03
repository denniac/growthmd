import 'package:growthmd/core/ui/widgets/custom_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';
import 'package:growthmd/features/measurement/presentation/models/result_report_mapper.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/results_patient_header.dart';
import 'package:growthmd/features/measurement/presentation/view/growth_chart_section.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/new_measurement_button.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/share_result_button.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/share_result_sheet.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/z_score_reference_card.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/result_share_viewmodel.dart';
import 'package:growthmd/features/profile/domain/professional_profile.dart';
import 'package:growthmd/features/profile/presentation/viewmodel/profile_viewmodel.dart';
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
        color: Theme.of(context).colorScheme.primary,
        child: SafeArea(
          bottom: false,
          child: Consumer<MeasurementViewModel>(
            builder: (context, viewModel, _) => _body(context, viewModel),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, MeasurementViewModel viewModel) {
    final result = viewModel.result;

    // Reachable by tapping the tab before anything was calculated, so it needs
    // to say so rather than render a blank page. There is no header either: the
    // round has no patient, age or coverage to name yet.
    if (result == null) {
      return CustomScaffold(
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
    final cards = GrowthResultPresentation.fromResult(result);

    return CustomScaffold(
      body: ColoredBox(
        color: _contentBackground,
        child: Column(
          children: [
            ResultsPatientHeader(
              header: ResultsPatientHeaderPresentation.fromResult(
                result: result,
                patientName: viewModel.patientLabel ?? 'Paciente Anónimo',
              ),
            ),

            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: cards.map((result) {
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: GrowthResultCard.gap,
                            ),
                            child: GrowthResultCard(result: result),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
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
                    padding: const EdgeInsets.all(16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const ZScoreReferenceCard(),
                          const SizedBox(height: 12),
                          ShareResultButton(
                            onPressed: () =>
                                _openShareSheet(context, viewModel, result),
                          ),
                          const SizedBox(height: 12),
                          NewMeasurementButton(
                            onPressed: () {
                              viewModel.startNewMeasurement();
                              onNewMeasurement?.call();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openShareSheet(
    BuildContext context,
    MeasurementViewModel viewModel,
    GrowthResult result,
  ) {
    ProfessionalProfile? professional;
    try {
      professional = context.read<ProfileViewModel>().profile;
    } on ProviderNotFoundException {
      professional = null;
    }

    final report = ResultReportMapper.fromRound(
      result: result,
      measurements: viewModel.measurements,
      patientName: viewModel.patientLabel ?? 'Paciente Anónimo',
      patientNuip: viewModel.patient?.nuip,
      professionalName: professional?.fullName,
      professionalSubtitle: professional?.subtitle,
    );

    context.read<ResultShareViewModel>().clearFeedback();

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 500),
        reverseDuration: const Duration(milliseconds: 250),
      ),
      builder: (_) => ShareResultSheet(report: report),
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
