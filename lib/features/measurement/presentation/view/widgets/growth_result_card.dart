import 'package:material_ui/material_ui.dart';
import 'package:growthmd/core/ui/theme/color_shades.dart';
import 'package:growthmd/features/history/presentation/view/widgets/measurement_status_badge.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_status.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_result_presentation.dart';

/// A compact, horizontal summary of one WHO growth indicator.
///
/// ```text
/// ┌────────────────────────────────────────────────┐
/// │ PESO / EDAD                              ● Normal│
/// │ 9.5 kg · P65     Z +0.39                        │
/// └────────────────────────────────────────────────┘
/// ```
///
/// This widget only presents [result]. Calculations, percentile values and
/// clinical classification remain in the domain and presentation layers.
class GrowthResultCard extends StatelessWidget {
  const GrowthResultCard({super.key, required this.result});

  /// Shared height keeps a group of indicator cards visually aligned.
  static const double height = 70;
  static const double cornerRadius = 12;
  static const double borderWidth = 1;
  static const double gap = 10;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 11,
  );

  final GrowthResultPresentation result;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: result.status.outlineColor,
          width: borderWidth,
        ),
        borderRadius: BorderRadius.circular(cornerRadius),
      ),
      padding: _padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      result.icon,
                      size: 11,
                      color: const Color.fromRGBO(100, 116, 139, 1),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        result.indicatorLabel,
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
                  ],
                ),
                const SizedBox(height: 5),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _MeasurementLine(result: result),
                  ),
                ),
              ],
            ),
          ),
          MeasurementStatusBadge(status: result.status),
        ],
      ),
    );
  }
}

class _MeasurementLine extends StatelessWidget {
  const _MeasurementLine({required this.result});

  final GrowthResultPresentation result;

  static const Color _dataColor = Color.fromRGBO(100, 116, 139, 1);

  static const TextStyle _valueStyle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    fontFamily: 'JetBrains Mono',
  );

  static const TextStyle _unitStyle = TextStyle(
    fontSize: 11,
    color: Color(0xFF8EA5BC),
  );

  static const TextStyle _metadataStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: _dataColor,
  );

  static const TextStyle _metadataNumberStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    fontFamily: 'JetBrains Mono',
    color: _dataColor,
  );

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: result.valueLabel, style: _valueStyle),
          TextSpan(text: ' ${result.unitLabel}', style: _unitStyle),
          const TextSpan(text: '  ·  ', style: _metadataStyle),
          TextSpan(text: result.percentileLabel, style: _metadataNumberStyle),
          const TextSpan(text: '     ', style: _metadataStyle),
          const TextSpan(text: 'Z ', style: _metadataStyle),
          TextSpan(text: result.zScoreLabel, style: _metadataNumberStyle),
        ],
      ),
      maxLines: 1,
      softWrap: false,
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  const _StatusIndicator({required this.status});

  final GrowthStatus status;

  static const double _dotSize = 7;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: _dotSize,
          height: _dotSize,
          decoration: BoxDecoration(
            color: status.interpretationColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          status.label,
          maxLines: 1,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: status.interpretationColor,
          ),
        ),
      ],
    );
  }
}

/// Centralizes the visual palette for each clinical status.
extension GrowthStatusVisuals on GrowthStatus {
  Color get color => switch (this) {
    GrowthStatus.normal => const Color(0xFF08A850),
    GrowthStatus.watch => const Color(0xFFE28A00),
    GrowthStatus.alert => const Color(0xFFED1C24),
  };

  Color get outlineColor => _paletteFor(this).outline;

  Color get interpretationColor => _paletteFor(this).interpretation;
}

class _StatusPalette {
  _StatusPalette(this.color)
    : outline = lighten(color, _outlineLift),
      interpretation = darken(color, _interpretationDip);

  static const double _outlineLift = 0.1;
  static const double _interpretationDip = 0.14;

  final Color color;
  final Color outline;
  final Color interpretation;
}

final Map<GrowthStatus, _StatusPalette> _palettes = {
  for (final status in GrowthStatus.values)
    status: _StatusPalette(status.color),
};

_StatusPalette _paletteFor(GrowthStatus status) => _palettes[status]!;
