import 'package:growthmd/domain/models/growth_status.dart';
import 'package:growthmd/ui/core/themes/color_shades.dart';
import 'package:material_ui/material_ui.dart';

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
