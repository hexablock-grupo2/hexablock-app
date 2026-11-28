import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/board_view.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_boards.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_game_setups.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_game_view_model.dart';
import 'package:hexablock_app/adapters/presentation/game/game_screen_state.dart';
import 'package:hexablock_app/adapters/presentation/game/game_view_model.dart';

/// Three cells: (0,0) and (1,0) empty, (0,1) red.
FakeGameViewModel _game({
  int? undoLimit,
  bool redo = false,
  int moveLimit = 10,
  String? levelId,
}) => FakeGameViewModel(
  variantId: 'test-variant',
  levelId: levelId,
  setup: FakeGameSetup(
    board: const BoardView([
      CellView(q: 0, r: 0),
      CellView(q: 1, r: 0),
      CellView(q: 0, r: 1, color: 'red'),
    ]),
    tray: [
      fakePiece([(0, 0)], 'blue'),
    ],
    trayKind: TrayKind.pieces,
    hud: const [HudStatKind.score, HudStatKind.moves],
    undoLimit: undoLimit,
    redo: redo,
    moveLimit: moveLimit,
    levelCount: 3,
  ),
);

CellView _cell(IGameViewModel game, int q, int r) =>
    game.state.board.cells.firstWhere((c) => c.q == q && c.r == r);

int _stat(IGameViewModel game, HudStatKind kind) =>
    game.state.hud.firstWhere((s) => s.kind == kind).value;

void main() {
  test('should_fill_cell_and_add_points_when_empty_cell_is_tapped', () async {
    // Arrange
    final game = _game();

    // Act
    await game.play(const TapCell(0, 0));

    // Assert
    expect(_cell(game, 0, 0).color, 'blue');
    expect(_stat(game, HudStatKind.score), 10);
    expect(_stat(game, HudStatKind.moves), 1);
  });

  test('should_empty_cell_when_filled_cell_is_tapped', () async {
    // Arrange
    final game = _game();

    // Act
    await game.play(const TapCell(0, 1));

    // Assert
    expect(_cell(game, 0, 1).color, isNull);
  });

  test('should_restore_previous_board_when_move_is_undone', () async {
    // Arrange
    final game = _game(undoLimit: 0, redo: true);
    await game.play(const TapCell(0, 0));

    // Act
    await game.undo();

    // Assert
    expect(_cell(game, 0, 0).color, isNull);
    expect(_stat(game, HudStatKind.score), 0);
    expect(game.state.canRedo, isTrue);
  });

  test('should_reapply_move_when_undone_move_is_redone', () async {
    // Arrange
    final game = _game(undoLimit: 0, redo: true);
    await game.play(const TapCell(0, 0));
    await game.undo();

    // Act
    await game.redo();

    // Assert
    expect(_cell(game, 0, 0).color, 'blue');
    expect(game.state.canRedo, isFalse);
  });

  test('should_not_offer_undo_when_variant_has_no_undo', () async {
    // Arrange
    final game = _game();
    await game.play(const TapCell(0, 0));

    // Act
    await game.undo();

    // Assert
    expect(game.state.showUndo, isFalse);
    expect(_cell(game, 0, 0).color, 'blue');
  });

  test('should_undo_only_the_last_move_when_undo_is_limited_to_one', () async {
    // Arrange
    final game = _game(undoLimit: 1);
    await game.play(const TapCell(0, 0));
    await game.play(const TapCell(0, 1));

    // Act
    await game.undo();
    await game.undo();

    // Assert
    expect(_cell(game, 0, 1).color, 'red');
    expect(_cell(game, 0, 0).color, 'blue');
    expect(game.state.canUndo, isFalse);
  });

  test('should_win_with_next_level_when_board_is_filled', () async {
    // Arrange
    final game = _game(levelId: 'test-variant-01');

    // Act
    await game.play(const TapCell(0, 0));
    await game.play(const TapCell(1, 0));

    // Assert
    expect(game.state.outcome, GameOutcomeView.victory);
    final result = game.state.result!;
    expect(result.victory, isTrue);
    expect(result.score, 20);
    expect(result.stars, 3);
    expect(result.nextLevelId, 'test-variant-02');
  });

  test('should_lose_when_move_limit_is_reached', () async {
    // Arrange
    final game = _game(moveLimit: 2);

    // Act
    await game.play(const TapCell(0, 1));
    await game.play(const TapCell(0, 1));

    // Assert
    expect(game.state.outcome, GameOutcomeView.defeat);
    expect(game.state.result!.victory, isFalse);
    expect(game.state.result!.stars, isNull);
  });

  test('should_ignore_moves_when_game_is_paused', () async {
    // Arrange
    final game = _game();
    await game.pause();

    // Act
    await game.play(const TapCell(0, 0));

    // Assert
    expect(game.state.paused, isTrue);
    expect(_cell(game, 0, 0).color, isNull);
  });

  test(
    'should_fill_first_empty_cell_with_a_two_when_board_is_swiped',
    () async {
      // Arrange
      final game = _game();

      // Act
      await game.play(const Swipe(SwipeDirection.west));

      // Assert
      expect(_cell(game, 0, 0).label, '2');
      expect(game.state.message?.kind, GameMessageKind.merged);
    },
  );

  test('should_reset_board_when_game_restarts', () async {
    // Arrange
    final game = _game();
    await game.play(const TapCell(0, 0));

    // Act
    await game.restart();

    // Assert
    expect(_cell(game, 0, 0).color, isNull);
    expect(_stat(game, HudStatKind.moves), 0);
  });

  test('should_have_a_fake_setup_for_every_statement_variant', () {
    // Arrange
    const variants = ['hexa-lines', 'hexa-fit', 'hexa-sort', 'hexa-merge'];

    // Act
    final games = [
      for (final id in variants) FakeGameViewModel.forVariant(id, null),
    ];

    // Assert
    expect(
      games.map((g) => g.state.board.cells.isNotEmpty),
      everyElement(isTrue),
    );
  });
}
