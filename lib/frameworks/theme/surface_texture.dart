import 'package:material_ui/material_ui.dart';

/// A faint pattern laid over every screen, as data: one square tile that
/// repeats. Lengths are in logical pixels.
@immutable
class SurfaceTexture {
  const SurfaceTexture({
    required this.tileSize,
    this.lines = const [],
    this.marks = const [],
  });

  static const SurfaceTexture none = SurfaceTexture(tileSize: 0);

  /// The side of the tile. A whole number of steps of each layer fits in it,
  /// so the edges of two tiles do not show.
  final double tileSize;
  final List<TextureLines> lines;
  final List<TextureMarks> marks;

  bool get isEmpty => lines.isEmpty && marks.isEmpty;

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
/// [step]. Each one stays in its square, so two marks of a layer never add up
/// into something darker than their own colour.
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
