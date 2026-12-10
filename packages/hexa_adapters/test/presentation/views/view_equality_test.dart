import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

/// A panel built from new lists on every call, so equal panels never share
/// a list.
PanelView _panel({required List<String> chips}) => PanelView(
  tray: TrayView('tray.nextStack', [
    TrayItemView(
      shape: BoardView([
        CellView(q: 0, r: 0, layers: [...chips]),
      ]),
      selected: false,
    ),
  ]),
  stats: [const StatView('stat.goals', 1, total: Optional.of(3))],
);

/// Built at run time, so two calls never give the same const instance.
GameMessageView _message(Map<String, int> args) =>
    GameMessageView('message.merged', args: args);

BoardGesture _place(int trayIndex) => PlaceTrayItem(trayIndex, 2, -1);

BoardGesture _tap(int q) => TapCell(q, -1);

void main() {
  group('view values', () {
    test('should_be_equal_when_views_have_same_values', () {
      // Arrange
      final first = _panel(chips: ['red', 'blue']);
      final second = _panel(chips: ['red', 'blue']);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test('should_differ_when_cell_layers_are_in_another_order', () {
      // Arrange
      final first = _panel(chips: ['red', 'blue']);
      final second = _panel(chips: ['blue', 'red']);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isFalse);
    });

    test('should_differ_when_one_board_can_stack_and_the_other_cannot', () {
      // Arrange
      const cells = [CellView(q: 0, r: 0)];
      const stacking = BoardView(cells, cellsCanStack: true);
      const flat = BoardView(cells);

      // Act
      final equal = stacking == flat;

      // Assert
      expect(equal, isFalse);
    });

    test('should_be_equal_when_message_args_are_in_another_order', () {
      // Arrange
      final first = _message({'a': 2, 'b': 4});
      final second = _message({'b': 4, 'a': 2});

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });
  });

  group('BoardGesture', () {
    test('should_be_equal_when_gestures_have_same_values', () {
      // Arrange
      final first = _place(1);
      final second = _place(1);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test('should_differ_when_gestures_are_of_different_kinds', () {
      // Arrange
      final tap = _tap(2);
      final place = _place(0);

      // Act
      final equal = tap == place;

      // Assert
      expect(equal, isFalse);
    });
  });
}
