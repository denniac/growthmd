import 'package:flutter/material.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';
import 'package:growthmd/features/measurement/presentation/view/widgets/growth_result_card.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:provider/provider.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});

  @override
  Widget build(BuildContext context) {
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
          final result = viewModel.result;

          // Reachable by tapping the tab before anything was calculated, so it
          // needs to say so rather than render a blank page.
          if (result == null) {
            return const _EmptyResults();
          }

          // One card per indicator the round produced, in the clinical reading
          // order. The list is built from the collection, so an indicator that
          // stops being computed disappears from the results on its own.
          final cards = GrowthResultPresentation.fromResult(result);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _PatientSummary(
                    label: viewModel.patientLabel ?? 'Paciente no registrado',
                    result: result,

                    // The position every standard in the round was read at, said
                    // once here instead of under each card: it is the same for
                    // every age-based indicator, so repeating it per card would
                    // be eight readings of one fact.
                    reference: GrowthResultPresentation.referenceSummary(cards),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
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

              const SliverToBoxAdapter(child: _ProvenanceLine()),
            ],
          );
        },
      ),
    );
  }
}

/// Who the percentiles belong to, the demographics they were computed for and
/// the reference position they were read at.
class _PatientSummary extends StatelessWidget {
  const _PatientSummary({
    required this.label,
    required this.result,
    required this.reference,
  });

  final String label;
  final GrowthResult result;

  /// The reference the round was scored at, as one line. Empty when the round
  /// produced nothing to read a reference from.
  final String reference;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E7EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF101820),
            ),
          ),

          const SizedBox(height: 6),

          Text(
            '${sexLabel(result.profile.sex)} · ${ageLabel(result.profile.months)}',
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),

          // Provenance, in the lightest of the three: the reader needs it to
          // trust the number below, not to read it.
          if (reference.isNotEmpty) ...[
            const SizedBox(height: 4),

            Text(
              reference,
              style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Where the numbers came from, and that they were computed on the device.
class _ProvenanceLine extends StatelessWidget {
  const _ProvenanceLine();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Text(
        'Estándares OMS 2006 · Cálculo local · Sin conexión',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
      ),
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
