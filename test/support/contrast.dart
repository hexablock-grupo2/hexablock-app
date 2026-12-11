import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// WCAG contrast ratio of two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// The lowest contrast of [ink] on [surface], alone and with each of the
/// see-through [veils] laid over both.
double contrastUnder(Iterable<Color> veils, Color ink, Color surface) => [
  contrast(ink, surface),
  for (final veil in veils)
    contrast(Color.alphaBlend(veil, ink), Color.alphaBlend(veil, surface)),
].reduce(math.min);
