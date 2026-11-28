// FAKE DATA: starting position and capabilities per variant, imitating the
// statement mockups and the variability table (§1.5). Not real rules.

import '../board_view.dart';
import '../game/game_screen_state.dart';
import 'fake_boards.dart';

final class FakeGameSetup {
  const FakeGameSetup({
    required this.board,
    required this.tray,
    required this.trayKind,
    required this.hud,
    this.undoLimit,
    this.redo = false,
    this.moveLimit = 30,
    this.levelCount = 0,
  });

  final BoardView board;
  final List<BoardView> tray;
  final TrayKind trayKind;
  final List<HudStatKind> hud;

  /// Null: no undo. 0: unlimited. n: only the last n moves.
  final int? undoLimit;
  final bool redo;

  /// The fake game is lost when this many moves are made without filling
  /// the board.
  final int moveLimit;

  /// Number of levels, 0 for endless variants.
  final int levelCount;

  bool get hasUndo => undoLimit != null;
}

final Map<String, FakeGameSetup> fakeGameSetups = {
  'hexa-lines': FakeGameSetup(
    board: fakeHexagon(
      radius: 4,
      colors: {
        for (var q = -4; q <= 3; q++) (q, 1): 'orange',
        (0, -3): 'purple',
        (1, -3): 'blue',
        (-2, -1): 'red',
        (2, -2): 'red',
        (1, 2): 'green',
        (-1, 3): 'purple',
      },
    ),
    tray: [
      fakePiece([(0, 0), (1, 0), (0, 1)], 'green'),
      fakePiece([(0, 0), (1, 0), (2, 0), (3, 0)], 'blue'),
      fakePiece([(0, 0), (0, 1), (-1, 2)], 'purple'),
    ],
    trayKind: TrayKind.pieces,
    hud: [HudStatKind.score, HudStatKind.best],
    moveLimit: 60,
  ),
  'hexa-fit': FakeGameSetup(
    board: fakeHexagon(
      colors: {
        (0, -2): 'red',
        (1, -2): 'red',
        (2, -2): 'red',
        (-1, 1): 'blue',
        (-2, 2): 'blue',
      },
    ),
    tray: [
      fakePiece([(0, 0), (1, 0), (2, 0), (1, 1)], 'green'),
      fakePiece([(0, 0), (0, 1), (1, 1)], 'purple'),
      fakePiece([(0, 0), (1, 0), (-1, 1), (0, 1), (1, 1)], 'orange'),
    ],
    trayKind: TrayKind.pieces,
    hud: [HudStatKind.level, HudStatKind.pieces, HudStatKind.moves],
    undoLimit: 0,
    redo: true,
    moveLimit: 20,
    levelCount: 15,
  ),
  'hexa-sort': FakeGameSetup(
    board: fakeHexagon(
      stacks: {
        (0, -1): ['purple', 'red', 'red'],
        (1, -1): ['blue', 'blue', 'blue', 'blue'],
        (0, 0): ['red', 'green', 'green'],
        (1, 0): ['green', 'green', 'green'],
        (-1, 1): ['orange', 'orange'],
      },
    ),
    tray: [
      const BoardView([
        CellView(q: 0, r: 0, color: 'green', layers: ['red', 'green', 'green']),
      ]),
    ],
    trayKind: TrayKind.nextStack,
    hud: [HudStatKind.level, HudStatKind.goals],
    moveLimit: 25,
    levelCount: 10,
  ),
  'hexa-merge': FakeGameSetup(
    board: fakeHexagon(
      numbers: {
        (0, -2): 4,
        (2, -2): 2,
        (0, -1): 8,
        (-2, 0): 8,
        (-1, 0): 32,
        (0, 0): 64,
        (1, 0): 32,
        (2, 0): 4,
      },
    ),
    tray: [
      const BoardView([CellView(q: 0, r: 0, color: 'yellow', label: '2')]),
      const BoardView([CellView(q: 0, r: 0, color: 'yellow', label: '4')]),
    ],
    trayKind: TrayKind.nextTiles,
    hud: [HudStatKind.score, HudStatKind.best],
    undoLimit: 1,
    moveLimit: 40,
  ),
};
