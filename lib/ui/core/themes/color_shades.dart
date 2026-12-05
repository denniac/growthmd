import 'package:material_ui/material_ui.dart';

/// Moves [color] [factor] of HSL lightness towards white.
///
/// HSL, not a straight channel scale: a tint of a saturated fill has to keep its
/// hue, and multiplying the channels of `#E28A00` towards white walks it
/// through orange into pink. Lightness is the axis a designer means by "the same
/// colour, a shade lighter", and it is clamped at `1.0` so a near-white input
/// saturates instead of wrapping.
Color lighten(Color color, [double factor = 0.1]) =>
    _shiftLightness(color, factor);

/// Moves [color] [factor] of HSL lightness towards black, clamped at `0.0`.
///
/// The counterpart of [lighten], and the reason this pair exists rather than a
/// generic [Color.lerp] towards a fixed grey: the two shifts are the ones a
/// palette needs, and they keep the hue of whatever they are given.
Color darken(Color color, [double factor = 0.1]) =>
    _shiftLightness(color, -factor);

Color _shiftLightness(Color color, double factor) {
  final hsl = HSLColor.fromColor(color);

  return hsl.withLightness((hsl.lightness + factor).clamp(0.0, 1.0)).toColor();
}
