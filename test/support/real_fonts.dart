import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The faces the app ships, loaded into the test's own font collection.
///
/// `flutter test` substitutes a font whose every glyph is exactly one em wide,
/// so text measured in a widget test is a proportion of the type sizes and
/// nothing else: a `15.3 kg/m²` measures as if every digit were a full em. That
/// is enough to assert a level is not cut, and not enough to assert the thing a
/// reader would notice - that the value of the card next to it is read at the
/// same size. That is a question about real glyph widths, so the real faces are
/// loaded for it.
Future<void> loadRealFonts() async {
  const faces = {
    'DM Sans': 'assets/fonts/DMSans-VariableFont_opsz,wght.ttf',
    'JetBrains Mono': 'assets/fonts/JetBrainsMono-VariableFont_wght.ttf',
  };

  for (final MapEntry(key: family, value: asset) in faces.entries) {
    final loader = FontLoader(family)..addFont(rootBundle.load(asset));
    await loader.load();
  }
}

/// How much of its own width a level had to give up to fit the card: `1` when
/// the text was painted at the size it asked for, less when it was scaled down.
///
/// A `FittedBox` lays its child out unconstrained, so the child's size is the
/// size it wants and the box's is the size it was given; the ratio between the
/// two is the scale a reader actually sees.
double scaleOf(WidgetTester tester, Finder level) {
  final box = tester.getSize(level);
  final text = tester.getSize(
    find.descendant(of: level, matching: find.byType(RichText)),
  );

  return (box.width / text.width).clamp(0, 1);
}
