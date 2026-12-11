import 'package:material_ui/material_ui.dart';

/// A faint pattern laid over every screen, as data. Lengths are in logical
/// pixels.
@immutable
class SurfaceTexture {
  const SurfaceTexture({this.lines = const [], this.marks = const []});

  static const SurfaceTexture none = SurfaceTexture();

  final List<TextureLines> lines;
  final List<TextureMarks> marks;

  /// Every colour the texture puts over the screen.
  List<Color> get colors => [
    for (final layer in lines) layer.color,
    for (final layer in marks) ...layer.colors,
  ];
}

/// Straight lines, one every [step].
@immutable
class TextureLines {
  const TextureLines({
    required this.color,
    required this.step,
    this.horizontal = false,
    this.vertical = false,
  });

  final Color color;
  final double step;
  final bool horizontal;
  final bool vertical;
}

/// Short strokes, one at a random place and angle in each square of side
/// [step]. Marks of one layer are spread out, so they hardly ever add up into
/// something darker than their own colour.
@immutable
class TextureMarks {
  const TextureMarks({
    required this.colors,
    required this.step,
    required this.width,
    required this.minLength,
    required this.maxLength,
  });

  /// Each mark takes one of these.
  final List<Color> colors;
  final double step;
  final double width;
  final double minLength;
  final double maxLength;
}
