import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/board_view.dart';
import 'package:hexablock_app/adapters/presentation/common/app_error.dart';
import 'package:hexablock_app/adapters/presentation/common/result.dart';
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
}) => FakeGameViewModel(
  variantId: 'test-variant',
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

GameScreenState _value(Result<GameScreenState, AppError> result) =>
    (result as Success<GameScreenState, AppError>).value;

String _errorCode(Result<GameScreenState, AppError> result) =>
    (result as Failure<GameScreenState, AppError>).error.code;

CellView _cell(GameScreenState state, int q, int r) =>
    state.board.cells.firstWhere((c) => c.q == q && c.r == r);

void main() {
  test('should_return_fresh_board_when_game_starts', () async {
    // Arrange
    final game = _game();

    // Act
    final result = await game.start(null);

    // Assert
    final state = _value(result);
    expect(state.moves, 0);
    expect(state.score, 0);
    expect(state.finished, isFalse);
  });

  test('should_fill_cell_and_add_points_when_empty_cell_is_tapped', () async {
    // Arrange
    final game = _game();
    await game.start(null);

    // Act
    final result = await game.play(const TapCell(0, 0));

    // Assert
    final state = _value(result);
    expect(_cell(state, 0, 0).color, 'blue');
    expect(state.score, 10);
    expect(state.moves, 1);
  });

  test('should_empty_cell_when_filled_cell_is_tapped', () async {
    // Arrange
    final game = _game();
    await game.start(null);

    // Act
    final result = await game.play(const TapCell(0, 1));

    // Assert
    expect(_cell(_value(result), 0, 1).color, isNull);
  });

  test('should_reject_move_when_tapped_cell_is_not_on_the_board', () async {
    // Arrange
    final game = _game();
    await game.start(null);

    // Act
    final result = await game.play(const TapCell(5, 5));

    // Assert
    expect(_errorCode(result), GameErrorCodes.moveRejected);
  });

  test('should_restore_previous_board_when_move_is_undone', () async {
    // Arrange
    final game = _game(undoLimit: 0, redo: true);
    await game.start(null);
    await game.play(const TapCell(0, 0));

    // Act
    final result = await game.undo();

    // Assert
    final state = _value(result);
    expect(_cell(state, 0, 0).color, isNull);
    expect(state.score, 0);
    expect(state.canRedo, isTrue);
  });

  test('should_reapply_move_when_undone_move_is_redone', () async {
    // Arrange
    final game = _game(undoLimit: 0, redo: true);
    await game.start(null);
    await game.play(const TapCell(0, 0));
    await game.undo();

    // Act
    final result = await game.redo();

    // Assert
    final state = _value(result);
    expect(_cell(state, 0, 0).color, 'blue');
    expect(state.canRedo, isFalse);
  });

  test('should_fail_undo_when_variant_has_no_undo', () async {
    // Arrange
    final game = _game();
    await game.start(null);
    await game.play(const TapCell(0, 0));

    // Act
    final result = await game.undo();

    // Assert
    expect(_errorCode(result), GameErrorCodes.nothingToUndo);
    expect(game.state.showUndo, isFalse);
    expect(_cell(game.state, 0, 0).color, 'blue');
  });

  test('should_undo_only_the_last_move_when_undo_is_limited_to_one', () async {
    // Arrange
    final game = _game(undoLimit: 1);
    await game.start(null);
    await game.play(const TapCell(0, 0));
    await game.play(const TapCell(0, 1));

    // Act
    await game.undo();
    final second = await game.undo();

    // Assert
    expect(_errorCode(second), GameErrorCodes.nothingToUndo);
    expect(_cell(game.state, 0, 1).color, 'red');
    expect(_cell(game.state, 0, 0).color, 'blue');
  });

  test('should_win_with_next_level_when_board_is_filled', () async {
    // Arrange
    final game = _game();
    await game.start('test-variant-01');
    await game.play(const TapCell(0, 0));

    // Act
    final result = await game.play(const TapCell(1, 0));

    // Assert
    final state = _value(result);
    expect(state.finished, isTrue);
    expect(state.outcome, GameOutcomeView.victory);
    final gameResult = state.result!;
    expect(gameResult.score, 20);
    expect(gameResult.stars, 3);
    expect(gameResult.nextLevelId, 'test-variant-02');
  });

  test('should_lose_when_move_limit_is_reached', () async {
    // Arrange
    final game = _game(moveLimit: 2);
    await game.start(null);
    await game.play(const TapCell(0, 1));

    // Act
    final result = await game.play(const TapCell(0, 1));

    // Assert
    final state = _value(result);
    expect(state.outcome, GameOutcomeView.defeat);
    expect(state.result!.victory, isFalse);
    expect(state.result!.stars, isNull);
  });

  test('should_reject_moves_when_game_is_paused', () async {
    // Arrange
    final game = _game();
    await game.start(null);
    await game.pause();

    // Act
    final result = await game.play(const TapCell(0, 0));

    // Assert
    expect(_errorCode(result), GameErrorCodes.moveRejected);
    expect(game.state.paused, isTrue);
    expect(_cell(game.state, 0, 0).color, isNull);
  });

  test('should_accept_moves_again_when_game_resumes', () async {
    // Arrange
    final game = _game();
    await game.start(null);
    await game.pause();

    // Act
    final resumed = await game.resume();
    final played = await game.play(const TapCell(0, 0));

    // Assert
    expect(_value(resumed).paused, isFalse);
    expect(played.isSuccess(), isTrue);
  });

  test(
    'should_fill_first_empty_cell_with_a_two_when_board_is_swiped',
    () async {
      // Arrange
      final game = _game();
      await game.start(null);

      // Act
      final result = await game.play(const Swipe(SwipeDirection.west));

      // Assert
      final state = _value(result);
      expect(_cell(state, 0, 0).label, '2');
      expect(state.message?.kind, GameMessageKind.merged);
    },
  );

  test('should_reset_board_when_game_starts_again', () async {
    // Arrange
    final game = _game();
    await game.start(null);
    await game.play(const TapCell(0, 0));

    // Act
    final result = await game.start(null);

    // Assert
    final state = _value(result);
    expect(_cell(state, 0, 0).color, isNull);
    expect(state.moves, 0);
  });

  test('should_report_no_saved_game_when_continuing', () async {
    // Arrange
    final game = _game();

    // Act
    final result = await game.continueGame();

    // Assert
    expect(_errorCode(result), GameErrorCodes.noSavedGame);
  });

  test('should_not_notify_listeners_when_player_acts', () async {
    // Arrange
    final game = _game();
    var notified = 0;
    game.addListener(() => notified++);

    // Act
    await game.start(null);
    await game.play(const TapCell(0, 0));
    await game.pause();

    // Assert
    expect(notified, 0);
  });

  test('should_reject_tap_on_empty_cell_when_variant_has_no_tray', () async {
    // Arrange
    final merge = FakeGameViewModel.forVariant('hexa-merge');
    await merge.start(null);

    // Act
    final result = await merge.play(const TapCell(1, -2));

    // Assert
    expect(_errorCode(result), GameErrorCodes.moveRejected);
    expect(merge.state.tray, isEmpty);
    expect(_cell(merge.state, 1, -2).label, isNull);
  });

  test('should_have_a_fake_setup_for_every_statement_variant', () {
    // Arrange
    const variants = ['hexa-lines', 'hexa-fit', 'hexa-sort', 'hexa-merge'];

    // Act
    final games = [for (final id in variants) FakeGameViewModel.forVariant(id)];

    // Assert
    expect(
      games.map((g) => g.state.board.cells.isNotEmpty),
      everyElement(isTrue),
    );
  });
}
