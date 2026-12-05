import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/ui/core/themes/color_shades.dart';

double _lightnessOf(Color color) => HSLColor.fromColor(color).lightness;

double _hueOf(Color color) => HSLColor.fromColor(color).hue;

/// The shift lands on whole 8-bit channels, so the hue it comes back with can
/// drift by a fraction of a degree and the lightness by a fraction of a percent.
const double _tolerance = 0.5;

void main() {
  const base = Color(0xFFE28A00);

  group('lighten', () {
    test('moves the colour towards white, keeping its hue', () {
      final lighter = lighten(base);

      expect(lighter, isNot(base));
      expect(_hueOf(lighter), closeTo(_hueOf(base), _tolerance));
      expect(_lightnessOf(lighter), closeTo(_lightnessOf(base) + 0.1, 0.01));
    });

    test('takes the factor it is given', () {
      expect(
        _lightnessOf(lighten(base, 0.25)),
        closeTo(_lightnessOf(base) + 0.25, 0.01),
      );
    });

    test('saturates at white instead of wrapping past it', () {
      const nearWhite = Color(0xFFFEFCF8);

      expect(lighten(nearWhite, 0.1), const Color(0xFFFFFFFF));
    });
  });

  group('darken', () {
    test('moves the colour towards black, keeping its hue', () {
      final darker = darken(base);

      expect(darker, isNot(base));
      expect(_hueOf(darker), closeTo(_hueOf(base), _tolerance));
      expect(_lightnessOf(darker), closeTo(_lightnessOf(base) - 0.1, 0.01));
    });

    test('saturates at black instead of wrapping past it', () {
      expect(darken(const Color(0xFF010203), 0.1), const Color(0xFF000000));
    });

    test('is the same shift as lighten in the other direction', () {
      expect(lighten(base, 0.1), darken(base, -0.1));
    });
  });
}
