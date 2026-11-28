// FAKE DATA: stands in for the engine until it exists. Delete this file when
// the composition root wires the real variant catalog.

import '../board_view.dart';
import '../home/variant_catalog.dart';
import '../home/variant_card_view.dart';

/// Returns the four variants with hand-made preview boards that imitate the
/// statement mockups.
class FakeVariantCatalog implements IVariantCatalog {
  const FakeVariantCatalog();

  @override
  Future<List<VariantCardView>> loadVariants() async => [
    VariantCardView(
      id: 'hexa-lines',
      title: 'HEXA LINES',
      preview: _hexagon(
        colors: {
          (-2, 0): 'orange',
          (-1, 0): 'orange',
          (0, 0): 'orange',
          (1, 0): 'orange',
          (2, 0): 'orange',
          (0, -2): 'purple',
          (1, -2): 'blue',
          (-1, 2): 'red',
          (1, 1): 'green',
        },
      ),
    ),
    VariantCardView(
      id: 'hexa-fit',
      title: 'HEXA FIT',
      preview: _hexagon(
        colors: {
          (0, -2): 'red',
          (1, -2): 'red',
          (2, -2): 'red',
          (-1, 1): 'blue',
          (-2, 2): 'blue',
          (-1, 2): 'blue',
          (0, 0): 'green',
          (1, 0): 'green',
        },
      ),
    ),
    VariantCardView(
      id: 'hexa-sort',
      title: 'HEXA SORT',
      preview: _hexagon(
        stacks: {
          (0, -1): ['purple', 'red', 'red'],
          (1, -1): ['blue', 'blue', 'blue', 'blue'],
          (0, 0): ['red', 'green', 'green'],
          (-1, 1): ['orange', 'orange'],
          (1, 0): ['green', 'green', 'green'],
        },
      ),
    ),
    VariantCardView(
      id: 'hexa-merge',
      title: 'HEXA MERGE',
      preview: _hexagon(
        numbers: {
          (0, -2): 4,
          (2, -2): 2,
          (0, -1): 8,
          (-2, 0): 8,
          (-1, 0): 32,
          (0, 0): 64,
          (1, 0): 32,
          (2, 0): 4,
          (0, 1): 16,
          (-2, 2): 128,
        },
      ),
    ),
  ];

  /// Hexagonal board of radius 2 (19 cells) with optional content per cell.
  static BoardView _hexagon({
    Map<(int, int), String> colors = const {},
    Map<(int, int), List<String>> stacks = const {},
    Map<(int, int), int> numbers = const {},
  }) {
    const radius = 2;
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
                (number == null ? null : _numberColor(number)),
            label: number?.toString(),
            layers: stack,
          ),
        );
      }
    }
    return BoardView(List.unmodifiable(cells));
  }

  static String _numberColor(int value) => switch (value) {
    <= 4 => 'yellow',
    <= 16 => 'blue',
    <= 32 => 'green',
    <= 64 => 'orange',
    _ => 'red',
  };
}
