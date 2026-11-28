// FAKE DATA helpers: hand-made boards for the fakes. Not engine code; the
// real boards will come from HexBoard<TCell> through a mapper.

import '../board_view.dart';

/// Hexagonal board of [radius] (radius 2 = 19 cells, radius 4 = 61 cells)
/// with optional content per axial coordinate.
BoardView fakeHexagon({
  int radius = 2,
  Map<(int, int), String> colors = const {},
  Map<(int, int), List<String>> stacks = const {},
  Map<(int, int), int> numbers = const {},
}) {
  final cells = <CellView>[];
  for (var q = -radius; q <= radius; q++) {
    final rMin = q < 0 ? -radius - q : -radius;
    final rMax = q > 0 ? radius - q : radius;
    for (var r = rMin; r <= rMax; r++) {
      final stack = stacks[(q, r)] ?? const <String>[];
      final number = numbers[(q, r)];
      cells.add(
        CellView(
          q: q,
          r: r,
          color:
              colors[(q, r)] ??
              (stack.isEmpty ? null : stack.last) ??
              (number == null ? null : fakeNumberColor(number)),
          label: number?.toString(),
          layers: stack,
        ),
      );
    }
  }
  return BoardView(List.unmodifiable(cells));
}

/// A piece: the given cells, all of one [color].
BoardView fakePiece(List<(int, int)> cells, String color) =>
    BoardView([for (final (q, r) in cells) CellView(q: q, r: r, color: color)]);

/// Colour token for a Hexa Merge number, like the mockup.
String fakeNumberColor(int value) => switch (value) {
  <= 4 => 'yellow',
  <= 16 => 'blue',
  <= 32 => 'green',
  <= 64 => 'orange',
  _ => 'red',
};
