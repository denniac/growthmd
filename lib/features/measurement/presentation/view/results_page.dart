import 'package:flutter/material.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/core/ui/widgets/custom_appbar.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/presentation/viewmodel/measurement_viewmodel.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:intl/intl.dart';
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

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _PatientSummary(
                label: viewModel.patientLabel ?? 'Paciente no registrado',
                result: result,
              ),

              const SizedBox(height: 16),

              for (final point in result.points)
                Padding(
                  key: ValueKey(point.indicator),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _IndicatorCard(point: point),
                ),

              const Text(
                'Estándares OMS 2006 · Cálculo local · Sin conexión',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Who the percentiles belong to, and the demographics they were computed for.
class _PatientSummary extends StatelessWidget {
  const _PatientSummary({required this.label, required this.result});

  final String label;
  final GrowthResult result;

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
            '${_sexLabel(result.profile.sex)} · ${_ageLabel(result.profile.months)}',
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

/// A single indicator: the measured value on the left, how far from the WHO
/// median it sits on the right, and the reference it was scored against.
class _IndicatorCard extends StatelessWidget {
  const _IndicatorCard({required this.point});

  final GrowthPoint point;

  @override
  Widget build(BuildContext context) {
    final indicator = point.indicator;
    final unit = indicator.unit;
    final status = point.status;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E7EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  indicator.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: Color.fromRGBO(100, 116, 139, 1),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              _StatusChip(status: status),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${point.value.toStringAsFixed(indicator.decimals)} $unit',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'JetBrains Mono',
                    color: Color(0xFF101820),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Z  ${_formatZScore(point.zScore)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'JetBrains Mono',
                      color: Color(0xFF101820),
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'Percentil ',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        TextSpan(
                          text: point.percentile.toStringAsFixed(0),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'JetBrains Mono',
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            'Mediana OMS ${point.m.toStringAsFixed(1)} $unit  ·  '
            'Referencia ${_referenceLabel(point.referencePosition)}',
            style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }
}

/// The state of the metric against the WHO distribution, so a glance separates
/// "in range" from "watch this" without reading the number.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final GrowthStatus status;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = switch (status) {
      GrowthStatus.normal => (const Color(0xFF206B7B), const Color(0xFFE0F2FE)),
      GrowthStatus.watch => (const Color(0xFFB45309), const Color(0xFFFEF3C7)),
      GrowthStatus.alert => (const Color(0xFFB91C1C), const Color(0xFFFEE2E2)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: foreground,
        ),
      ),
    );
  }
}

/// Presentation of the WHO indicators: the app-facing label, the unit the
/// measurement is expressed in, and how many decimals it is read with.
extension GrowthIndicatorPresentation on GrowthIndicator {
  String get label => switch (this) {
    GrowthIndicator.weightForAge => 'PESO / EDAD',
    GrowthIndicator.lengthForAge => 'TALLA / EDAD',
    GrowthIndicator.bmiForAge => 'IMC / EDAD',
    GrowthIndicator.headCircumferenceForAge => 'PERÍMETRO CEFÁLICO / EDAD',
    GrowthIndicator.weightForLength => 'PESO / TALLA',
    GrowthIndicator.weightForHeight => 'PESO / ESTATURA',
    GrowthIndicator.armCircumferenceForAge => 'P. BRAZAL / EDAD',
    GrowthIndicator.tricepsSkinfoldForAge => 'PLIEGUE TRÍCEPS / EDAD',
    GrowthIndicator.subscapularSkinfoldForAge => 'PLIEGUE SUBESCAPULAR / EDAD',
  };

  String get unit => switch (this) {
    GrowthIndicator.weightForAge ||
    GrowthIndicator.weightForLength ||
    GrowthIndicator.weightForHeight => 'kg',
    GrowthIndicator.lengthForAge ||
    GrowthIndicator.headCircumferenceForAge ||
    GrowthIndicator.armCircumferenceForAge => 'cm',
    GrowthIndicator.bmiForAge => 'kg/m²',
    GrowthIndicator.tricepsSkinfoldForAge ||
    GrowthIndicator.subscapularSkinfoldForAge => 'mm',
  };

  /// BMI is the only derived value, so it is the only one read with two
  /// decimals; everything else is a direct anthropometric measure.
  int get decimals => switch (this) {
    GrowthIndicator.bmiForAge => 2,
    _ => 1,
  };
}

/// A signed z-score, so the direction of the deviation is never ambiguous.
String _formatZScore(double zScore) =>
    '${zScore >= 0 ? '+' : '−'}${zScore.abs().toStringAsFixed(2)}';

/// The chip wording, in the state the metric is in.
extension GrowthStatusPresentation on GrowthStatus {
  String get label => switch (this) {
    GrowthStatus.normal => 'NORMAL',
    GrowthStatus.watch => 'VIGILAR',
    GrowthStatus.alert => 'ALERTA',
  };
}

String _sexLabel(Sex sex) => switch (sex) {
  Sex.female => 'Femenino',
  Sex.male => 'Masculino',
};

/// "9.6 meses" or "2 años 3 meses", whichever reads better for the age.
String _ageLabel(double months) {
  final rounded = double.parse(months.toStringAsFixed(1));

  if (rounded < 24) return '$rounded meses';

  final years = (rounded / 12).floor();
  final remainingMonths = rounded - years * 12;

  return remainingMonths == 0
      ? '$years años'
      : '$years años ${remainingMonths.toStringAsFixed(1)} meses';
}

String _referenceLabel(double position) =>
    '${NumberFormat('0.#').format(position)} meses';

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
