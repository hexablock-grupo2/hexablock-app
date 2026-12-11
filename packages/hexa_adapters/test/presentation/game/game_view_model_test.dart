import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../../support/fake_cell.dart';
import '../../support/fake_game.dart';
import '../../support/result_reading.dart';
import '../../support/scripted_command.dart';
import '../../support/test_clocks.dart';

typedef _ViewModel = GameViewModel<FakeCell, FakeMove, FakeState>;

_ViewModel _viewModel(
  FakeGame game, {
  VariantDescriptor? descriptor,
  GameUseCases<FakeMove, FakeState>? useCases,
  ITurnAnimationMapper<FakeState> animations = const NoTurnAnimations(),
  IIdleHintMapper<FakeState> hints = const NoIdleHint(),
  BoardView trayShape = BoardView.empty,
}) => GameViewModel(
  variant: descriptor ?? fakeDescriptor(),
  useCases: useCases ?? game.useCases(),
  board: BoardViewMapper<FakeCell>(FakeCellMapper()),
  gestures: FakeGestureMapper(),
  panel: FakePanelMapper(shape: trayShape),
  animations: animations,
  hints: hints,
  clock: FixedClock(DateTime.utc(2026, 12, 10)),
);

ScriptedCommand<T, FakeResponse> _answering<T>(FakeResponse response) =>
    ScriptedCommand.answering(Success(response));

ScriptedCommand<T, FakeResponse> _failing<T>(AppError error) =>
    ScriptedCommand.answering(Failure(error));

GameResult _result(GameOutcome outcome, {Optional<LevelId>? level}) =>
    GameResult(
      gameId: fakeGameId,
      levelId: level ?? const Optional.empty(),
      outcome: outcome,
      score: const Score(50),
      stars: const Optional.empty(),
    );

/// Fails to animate any turn.
final class _BrokenAnimations implements ITurnAnimationMapper<FakeState> {
  @override
  TurnAnimation toAnimation(
    FakeState before,
    List<GameEvent> events,
    FakeState after,
  ) => throw StateError('boom');

  @override
  Set<String> sounds() => const {};
}

/// Hints the tray item [wiggle] and remembers what it was asked.
final class _RecordingHints implements IIdleHintMapper<FakeState> {
  final List<AllowedGestures> asked = [];

  @override
  IdleHint toHint(FakeState state, AllowedGestures allowed) {
    asked.add(allowed);
    return const IdleHint(wiggle: Optional.of(0));
  }
}

final class _BrokenHints implements IIdleHintMapper<FakeState> {
  @override
  IdleHint toHint(FakeState state, AllowedGestures allowed) =>
      throw StateError('boom');
}

void main() {
  group('GameViewModel start and continue', () {
    test('should_show_new_game_when_start_succeeds', () async {
      // Arrange
      const level = Optional.of(LevelId('fake-03'));
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 2, levelId: level)),
      );
      final viewModel = _viewModel(game);

      // Act
      final result = await viewModel.start(level);

      // Assert
      final state = valueOf(result);
      expect(game.start.requests.single.level, level);
      expect(state, viewModel.state);
      expect(state.levelId, level);
      expect(state.board.cells.where((c) => c.color.isPresent), hasLength(1));
      expect(state.panel.tray.items, hasLength(2));
      expect(state.score, 0);
      expect(state.message.isPresent, isFalse);
      expect(state.busy, isFalse);
    });

    test('should_keep_state_and_answer_error_when_start_fails', () async {
      // Arrange
      const error = AppError('level-not-found', 'No such level.');
      final viewModel = _viewModel(FakeGame(start: _failing(error)));
      final before = viewModel.state;

      // Act
      final result = await viewModel.start(const Optional.of(LevelId('x')));

      // Assert
      expect(errorOf(result), error);
      expect(viewModel.state.busy, isFalse);
      expect(viewModel.state.board, before.board);
      expect(viewModel.state.score, before.score);
    });

    test(
      'should_fail_with_no_active_game_when_continue_without_saved_game',
      () async {
        // Arrange
        final viewModel = _viewModel(FakeGame());

        // Act
        final result = await viewModel.continueGame();

        // Assert
        expect(errorOf(result), const AppError.noActiveGame());
        expect(viewModel.state.busy, isFalse);
      },
    );

    test(
      'should_fail_with_unreadable_data_when_saved_game_is_damaged',
      () async {
        // Arrange
        final viewModel = _viewModel(
          FakeGame(
            getActive: ScriptedCommand.answering(
              const Failure(AdapterErrors.unreadableData),
            ),
          ),
        );

        // Act
        final result = await viewModel.continueGame();

        // Assert
        expect(errorOf(result), AdapterErrors.unreadableData);
      },
    );

    test('should_show_paused_saved_game_when_continue_finds_it', () async {
      // Arrange
      final saved = fakeResponse(points: 70, moves: 4, paused: true);
      final viewModel = _viewModel(
        FakeGame(
          getActive: ScriptedCommand.answering(Success(Optional.of(saved))),
        ),
      );

      // Act
      final state = valueOf(await viewModel.continueGame());

      // Assert
      expect(state.paused, isTrue);
      expect(state.score, 70);
      expect(state.moves, 4);
      expect(state.scoreGained, 0);
      expect(state.message.isPresent, isFalse);
    });
  });

  group('GameViewModel play', () {
    test('should_answer_busy_when_action_in_flight', () async {
      // Arrange
      final game = FakeGame();
      final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
      final viewModel = _viewModel(
        game,
        useCases: game.useCases(movesBy: gate),
      );
      await viewModel.start(const Optional.empty());
      final inFlight = viewModel.play(const TapCell(0, 0));

      // Act
      final undo = await viewModel.undo();
      final second = await viewModel.play(const TapCell(1, 0));
      gate.release(Success(fakeResponse(points: 10)));
      await inFlight;

      // Assert
      expect(errorOf(undo), PresentationErrors.busy);
      expect(errorOf(second), PresentationErrors.busy);
      expect(game.undo.calls, 0);
      expect(gate.calls, 1);
      expect(viewModel.state.busy, isFalse);
    });

    test(
      'should_be_busy_while_action_runs_and_free_after_when_listening',
      () async {
        // Arrange
        final game = FakeGame();
        final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
        final viewModel = _viewModel(
          game,
          useCases: game.useCases(movesBy: gate),
        );
        await viewModel.start(const Optional.empty());
        final seenBusy = <bool>[];
        viewModel.addListener(() => seenBusy.add(viewModel.state.busy));

        // Act
        final inFlight = viewModel.play(const TapCell(0, 0));
        gate.release(Success(fakeResponse()));
        await inFlight;

        // Assert
        expect(seenBusy, [true, false]);
      },
    );

    test('should_free_busy_and_rethrow_when_use_case_throws', () async {
      // Arrange
      final game = FakeGame(
        applyMove: ScriptedCommand.throwing(StateError('boom')),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());

      // Act
      final play = viewModel.play(const TapCell(0, 0));

      // Assert
      await expectLater(play, throwsStateError);
      expect(viewModel.state.busy, isFalse);
    });

    test(
      'should_ignore_gesture_without_calling_use_case_when_not_a_move',
      () async {
        // Arrange
        final game = FakeGame();
        final viewModel = _viewModel(game);
        await viewModel.start(const Optional.empty());

        // Act
        final result = await viewModel.play(const Swipe(1));

        // Assert
        expect(errorOf(result), PresentationErrors.gestureIgnored);
        expect(game.applyMove.calls, 0);
        expect(viewModel.state.busy, isFalse);
      },
    );

    test(
      'should_answer_no_active_game_when_playing_before_a_game_is_loaded',
      () async {
        // Arrange
        final game = FakeGame();
        final viewModel = _viewModel(game);

        // Act
        final result = await viewModel.play(const TapCell(0, 0));

        // Assert
        expect(errorOf(result), const AppError.noActiveGame());
        expect(game.applyMove.calls, 0);
      },
    );

    test('should_apply_the_mapped_move_when_gesture_is_a_move', () async {
      // Arrange
      final game = FakeGame(
        applyMove: _answering(fakeResponse(points: 10, moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());

      // Act
      final state = valueOf(await viewModel.play(const TapCell(1, -1)));

      // Assert
      expect(game.applyMove.requests.single.move, const FakeMove(1, -1));
      expect(state.moves, 1);
      expect(state.score, 10);
    });

    test('should_report_points_gained_when_move_raises_the_score', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(points: 40)),
        applyMove: _answering(fakeResponse(points: 100, moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());

      // Act
      final state = valueOf(await viewModel.play(const TapCell(0, 0)));

      // Assert
      expect(state.scoreGained, 60);
      expect(
        state.message,
        const Optional.of(
          GameMessageView('message.pointsGained', args: {'points': 60}),
        ),
      );
    });

    test('should_report_no_message_when_move_scores_nothing', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(points: 40)),
        applyMove: _answering(fakeResponse(points: 40, moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());

      // Act
      final state = valueOf(await viewModel.play(const TapCell(0, 0)));

      // Assert
      expect(state.scoreGained, 0);
      expect(state.message.isPresent, isFalse);
    });

    test('should_clear_message_when_next_move_scores_nothing', () async {
      // Arrange
      final game = FakeGame(
        applyMove: ScriptedCommand([
          Success<FakeResponse, AppError>(fakeResponse(points: 30, moves: 1)),
          Success<FakeResponse, AppError>(fakeResponse(points: 30, moves: 2)),
        ]),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      await viewModel.play(const TapCell(0, 0));

      // Act
      final state = valueOf(await viewModel.play(const TapCell(1, 0)));

      // Assert
      expect(state.message.isPresent, isFalse);
    });

    test(
      'should_keep_state_and_answer_rejection_when_move_is_rejected',
      () async {
        // Arrange
        final rejection = AppError.rejected(
          const RejectionReason('cell-occupied'),
        );
        final game = FakeGame(applyMove: _failing(rejection));
        final viewModel = _viewModel(game);
        await viewModel.start(const Optional.empty());
        final before = viewModel.state;

        // Act
        final result = await viewModel.play(const TapCell(0, 0));

        // Assert
        expect(errorOf(result), rejection);
        expect(viewModel.state.busy, isFalse);
        expect(viewModel.state.score, before.score);
        expect(viewModel.state.moves, before.moves);
      },
    );
  });

  group('GameViewModel tray selection', () {
    test('should_mark_item_selected_when_selecting_tray_item', () async {
      // Arrange
      final viewModel = _viewModel(
        FakeGame(start: _answering(fakeResponse(trayCount: 3))),
      );
      await viewModel.start(const Optional.empty());

      // Act
      viewModel.selectTrayItem(const Optional.of(1));

      // Assert
      final items = viewModel.state.panel.tray.items;
      expect(viewModel.state.selectedTray, const Optional.of(1));
      expect(items.map((item) => item.selected), [false, true, false]);
    });

    test('should_clear_selection_when_selecting_empty', () async {
      // Arrange
      final viewModel = _viewModel(
        FakeGame(start: _answering(fakeResponse(trayCount: 3))),
      );
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(1));

      // Act
      viewModel.selectTrayItem(const Optional.empty());

      // Assert
      expect(viewModel.state.selectedTray.isPresent, isFalse);
      expect(viewModel.state.panel.tray.items.any((i) => i.selected), isFalse);
    });

    test('should_ignore_selection_when_index_is_out_of_range', () async {
      // Arrange
      final viewModel = _viewModel(
        FakeGame(start: _answering(fakeResponse(trayCount: 2))),
      );
      await viewModel.start(const Optional.empty());
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      // Act
      viewModel
        ..selectTrayItem(const Optional.of(2))
        ..selectTrayItem(const Optional.of(-1));

      // Assert
      expect(viewModel.state.selectedTray.isPresent, isFalse);
      expect(notifications, 0);
    });

    test('should_ignore_selection_when_no_game_is_loaded', () {
      // Arrange
      final viewModel = _viewModel(FakeGame());

      // Act
      viewModel.selectTrayItem(const Optional.of(0));

      // Assert
      expect(viewModel.state.selectedTray.isPresent, isFalse);
    });

    test(
      'should_place_selected_item_when_tapping_a_cell_with_selection',
      () async {
        // Arrange
        final game = FakeGame(
          start: _answering(fakeResponse(trayCount: 3)),
          applyMove: _answering(fakeResponse(trayCount: 2, moves: 1)),
        );
        final viewModel = _viewModel(game);
        await viewModel.start(const Optional.empty());
        viewModel.selectTrayItem(const Optional.of(2));

        // Act
        await viewModel.play(const TapCell(1, 0));

        // Assert
        expect(
          game.applyMove.requests.single.move,
          const FakeMove(1, 0, fromTray: 2),
        );
      },
    );

    test('should_clear_selection_when_move_succeeds', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 3)),
        applyMove: _answering(fakeResponse(trayCount: 2, moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(2));

      // Act
      final state = valueOf(await viewModel.play(const TapCell(1, 0)));

      // Assert
      expect(state.selectedTray.isPresent, isFalse);
      expect(state.panel.tray.items, hasLength(2));
      expect(state.panel.tray.items.any((item) => item.selected), isFalse);
    });

    test('should_keep_selection_when_the_selected_item_is_turned', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 3)),
        applyMove: _answering(fakeResponse(trayCount: 3, moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(1));

      // Act
      final state = valueOf(
        await viewModel.play(const RotateTrayItem(1, clockwise: true)),
      );

      // Assert
      expect(state.selectedTray, const Optional.of(1));
      expect(state.panel.tray.items.map((i) => i.selected), [
        false,
        true,
        false,
      ]);
    });

    test('should_keep_selection_when_turning_counterclockwise', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 3)),
        applyMove: _answering(fakeResponse(trayCount: 3, moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(2));

      // Act
      await viewModel.play(const RotateTrayItem(2, clockwise: false));

      // Assert
      expect(viewModel.state.selectedTray, const Optional.of(2));
    });

    test('should_clear_selection_when_another_item_is_turned', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 3)),
        applyMove: _answering(fakeResponse(trayCount: 3, moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(1));

      // Act
      await viewModel.play(const RotateTrayItem(0, clockwise: true));

      // Assert
      expect(viewModel.state.selectedTray.isPresent, isFalse);
    });

    test('should_clear_selection_when_the_tray_loses_that_place', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 3)),
        applyMove: _answering(fakeResponse(trayCount: 1, moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(2));

      // Act
      await viewModel.play(const RotateTrayItem(2, clockwise: true));

      // Assert
      expect(viewModel.state.selectedTray.isPresent, isFalse);
      expect(viewModel.state.panel.tray.items.any((i) => i.selected), isFalse);
    });

    test('should_place_the_turned_item_when_a_cell_is_tapped_after', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 3)),
        applyMove: _answering(fakeResponse(trayCount: 3, moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(1));
      await viewModel.play(const RotateTrayItem(1, clockwise: true));

      // Act
      await viewModel.play(const TapCell(1, 0));

      // Assert
      expect(
        game.applyMove.requests.last.move,
        const FakeMove(1, 0, fromTray: 1),
      );
    });

    test('should_keep_selection_when_move_is_rejected', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 3)),
        applyMove: _failing(
          AppError.rejected(const RejectionReason('cell-occupied')),
        ),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(2));

      // Act
      await viewModel.play(const TapCell(1, 0));

      // Assert
      expect(viewModel.state.selectedTray, const Optional.of(2));
      expect(viewModel.state.panel.tray.items[2].selected, isTrue);
    });

    test('should_keep_selection_when_gesture_is_ignored', () async {
      // Arrange
      final game = FakeGame(start: _answering(fakeResponse(trayCount: 3)));
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(1));

      // Act
      await viewModel.play(const Swipe(0));

      // Assert
      expect(viewModel.state.selectedTray, const Optional.of(1));
    });

    test(
      'should_pass_drop_gesture_unchanged_when_tray_item_is_dropped',
      () async {
        // Arrange
        final game = FakeGame(start: _answering(fakeResponse(trayCount: 3)));
        final viewModel = _viewModel(game);
        await viewModel.start(const Optional.empty());
        viewModel.selectTrayItem(const Optional.of(0));

        // Act
        await viewModel.play(const PlaceTrayItem(2, -1, 1));

        // Assert
        expect(
          game.applyMove.requests.single.move,
          const FakeMove(-1, 1, fromTray: 2),
        );
      },
    );

    test('should_ignore_selection_when_an_action_is_in_flight', () async {
      // Arrange
      final game = FakeGame(start: _answering(fakeResponse(trayCount: 3)));
      final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
      final viewModel = _viewModel(
        game,
        useCases: game.useCases(movesBy: gate),
      );
      await viewModel.start(const Optional.empty());
      final inFlight = viewModel.play(const TapCell(0, 0));

      // Act
      viewModel.selectTrayItem(const Optional.of(1));

      // Assert
      expect(viewModel.state.selectedTray.isPresent, isFalse);
      gate.release(Success(fakeResponse(trayCount: 3)));
      await inFlight;
      expect(viewModel.state.selectedTray.isPresent, isFalse);
    });
  });

  group('GameViewModel game end', () {
    test('should_fill_result_and_stop_timer_when_move_ends_the_game', () async {
      // Arrange
      final finished = _result(
        GameOutcome.victory,
        level: const Optional.of(LevelId('fake-02')),
      );
      final game = FakeGame(
        applyMove: _answering(
          fakeResponse(
            points: 50,
            moves: 9,
            outcome: GameOutcome.victory,
            playedTime: const Optional.of(Duration(seconds: 12)),
            result: Optional.of(finished),
            levelId: const Optional.of(LevelId('fake-02')),
          ),
        ),
      );
      final viewModel = _viewModel(
        game,
        descriptor: fakeDescriptor(timed: true),
      );
      await viewModel.start(const Optional.of(LevelId('fake-02')));

      // Act
      final state = valueOf(await viewModel.play(const TapCell(0, 0)));

      // Assert
      expect(state.finished, isTrue);
      expect(state.outcome, GameOutcome.victory);
      expect(state.result, Optional.of(finished));
      expect(state.levelId, const Optional.of(LevelId('fake-02')));
      expect(state.timerRunning, isFalse);
      expect(state.playedTime, const Optional.of(Duration(seconds: 12)));
    });

    test('should_show_level_when_saved_level_game_is_continued', () async {
      // Arrange
      const level = Optional.of(LevelId('fake-07'));
      final game = FakeGame(
        getActive: ScriptedCommand.answering(
          Success(Optional.of(fakeResponse(levelId: level))),
        ),
        applyMove: _answering(fakeResponse(moves: 1, levelId: level)),
      );
      final viewModel = _viewModel(game);

      // Act
      final continued = valueOf(await viewModel.continueGame());
      final played = valueOf(await viewModel.play(const TapCell(0, 0)));

      // Assert
      expect(continued.levelId, level);
      expect(played.levelId, level);
    });

    test('should_show_no_level_when_saved_endless_game_is_continued', () async {
      // Arrange
      final game = FakeGame(
        getActive: ScriptedCommand.answering(
          Success(Optional.of(fakeResponse())),
        ),
      );
      final viewModel = _viewModel(game);

      // Act
      final state = valueOf(await viewModel.continueGame());

      // Assert
      expect(state.levelId.isPresent, isFalse);
    });

    test(
      'should_ignore_gesture_without_calling_use_case_when_game_is_over',
      () async {
        // Arrange
        final game = FakeGame(
          applyMove: _answering(
            fakeResponse(
              outcome: GameOutcome.defeat,
              result: Optional.of(_result(GameOutcome.defeat)),
            ),
          ),
        );
        final viewModel = _viewModel(game);
        await viewModel.start(const Optional.empty());
        await viewModel.play(const TapCell(0, 0));

        // Act
        final result = await viewModel.play(const TapCell(1, 0));

        // Assert
        expect(errorOf(result), PresentationErrors.gestureIgnored);
        expect(game.applyMove.calls, 1);
      },
    );

    test('should_ignore_selection_when_game_is_over', () async {
      // Arrange
      final game = FakeGame(
        applyMove: _answering(
          fakeResponse(
            trayCount: 2,
            outcome: GameOutcome.defeat,
            result: Optional.of(_result(GameOutcome.defeat)),
          ),
        ),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      await viewModel.play(const TapCell(0, 0));

      // Act
      viewModel.selectTrayItem(const Optional.of(0));

      // Assert
      expect(viewModel.state.selectedTray.isPresent, isFalse);
    });
  });

  group('GameViewModel undo, redo and pause', () {
    test('should_show_undo_and_redo_flags_when_response_allows_them', () async {
      // Arrange
      final game = FakeGame(
        undo: _answering(fakeResponse(canRedo: true)),
        applyMove: _answering(fakeResponse(canUndo: true)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());

      // Act
      final played = valueOf(await viewModel.play(const TapCell(0, 0)));
      final undone = valueOf(await viewModel.undo());

      // Assert
      expect(played.canUndo, isTrue);
      expect(played.canRedo, isFalse);
      expect(undone.canUndo, isFalse);
      expect(undone.canRedo, isTrue);
    });

    test('should_hide_undo_and_redo_when_descriptor_lacks_them', () async {
      // Arrange
      final viewModel = _viewModel(
        FakeGame(),
        descriptor: fakeDescriptor(hasUndo: false, hasRedo: false),
      );

      // Act
      final state = valueOf(await viewModel.start(const Optional.empty()));

      // Assert
      expect(state.showUndo, isFalse);
      expect(state.showRedo, isFalse);
    });

    test('should_not_report_gain_when_undo_lowers_the_score', () async {
      // Arrange
      final game = FakeGame(
        applyMove: _answering(fakeResponse(points: 80, moves: 1)),
        undo: _answering(fakeResponse(points: 20, moves: 2)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      await viewModel.play(const TapCell(0, 0));

      // Act
      final state = valueOf(await viewModel.undo());

      // Assert
      expect(state.score, 20);
      expect(state.scoreGained, 0);
      expect(state.message.isPresent, isFalse);
    });

    test('should_report_gain_when_redo_raises_the_score', () async {
      // Arrange
      final game = FakeGame(
        undo: _answering(fakeResponse(points: 20)),
        redo: _answering(fakeResponse(points: 80)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      await viewModel.undo();

      // Act
      final state = valueOf(await viewModel.redo());

      // Assert
      expect(state.scoreGained, 60);
      expect(
        state.message,
        const Optional.of(
          GameMessageView('message.pointsGained', args: {'points': 60}),
        ),
      );
    });

    test('should_answer_rejection_when_nothing_to_undo', () async {
      // Arrange
      final rejection = AppError.rejected(
        const RejectionReason('nothing-to-undo'),
      );
      final viewModel = _viewModel(FakeGame(undo: _failing(rejection)));
      await viewModel.start(const Optional.empty());

      // Act
      final result = await viewModel.undo();

      // Assert
      expect(errorOf(result), rejection);
      expect(viewModel.state.busy, isFalse);
    });

    test('should_clear_selection_when_undo_succeeds', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 3)),
        undo: _answering(fakeResponse(trayCount: 3)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(1));

      // Act
      final state = valueOf(await viewModel.undo());

      // Assert
      expect(state.selectedTray.isPresent, isFalse);
    });

    test('should_run_timer_when_timed_game_is_not_paused', () async {
      // Arrange
      final game = FakeGame(
        start: _answering(
          fakeResponse(playedTime: const Optional.of(Duration.zero)),
        ),
      );
      final viewModel = _viewModel(
        game,
        descriptor: fakeDescriptor(timed: true),
      );

      // Act
      final state = valueOf(await viewModel.start(const Optional.empty()));

      // Assert
      expect(state.timerRunning, isTrue);
      expect(state.playedTime, const Optional.of(Duration.zero));
      expect(state.capturedAt, DateTime.utc(2026, 12, 10));
    });

    test('should_not_run_timer_when_game_has_no_stopwatch', () async {
      // Arrange
      final viewModel = _viewModel(FakeGame());

      // Act
      final state = valueOf(await viewModel.start(const Optional.empty()));

      // Assert
      expect(state.timerRunning, isFalse);
      expect(state.playedTime.isPresent, isFalse);
    });

    test(
      'should_stop_timer_when_game_is_paused_and_run_when_resumed',
      () async {
        // Arrange
        const played = Optional.of(Duration(seconds: 5));
        final game = FakeGame(
          start: _answering(fakeResponse(playedTime: played)),
          setPaused: ScriptedCommand([
            Success<FakeResponse, AppError>(
              fakeResponse(paused: true, playedTime: played),
            ),
            Success<FakeResponse, AppError>(fakeResponse(playedTime: played)),
          ]),
        );
        final viewModel = _viewModel(
          game,
          descriptor: fakeDescriptor(timed: true),
        );
        await viewModel.start(const Optional.empty());

        // Act
        final paused = valueOf(await viewModel.pause());
        final resumed = valueOf(await viewModel.resume());

        // Assert
        expect(paused.paused, isTrue);
        expect(paused.timerRunning, isFalse);
        expect(resumed.paused, isFalse);
        expect(resumed.timerRunning, isTrue);
        expect(game.setPaused.requests.map((r) => r.paused), [true, false]);
      },
    );

    test('should_answer_no_active_game_when_pausing_without_a_game', () async {
      // Arrange
      final viewModel = _viewModel(
        FakeGame(setPaused: _failing(const AppError.noActiveGame())),
      );

      // Act
      final result = await viewModel.pause();

      // Assert
      expect(errorOf(result), const AppError.noActiveGame());
    });
  });

  group('GameViewModel pause during an action', () {
    /// A view model with a started game whose next move waits on [gate].
    Future<_ViewModel> inPlay(
      FakeGame game,
      GatedCommand<ApplyMove<FakeMove>, FakeResponse> gate,
    ) async {
      final viewModel = _viewModel(
        game,
        useCases: game.useCases(movesBy: gate),
      );
      await viewModel.start(const Optional.empty());
      return viewModel;
    }

    test(
      'should_pause_after_the_move_when_pause_arrives_during_a_move',
      () async {
        // Arrange
        final game = FakeGame(
          setPaused: _answering(
            fakeResponse(points: 10, moves: 1, paused: true),
          ),
        );
        final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
        final viewModel = await inPlay(game, gate);
        final inFlight = viewModel.play(const TapCell(0, 0));

        // Act
        final early = await viewModel.pause();
        final pausedBeforeMoveEnded = game.setPaused.calls;
        gate.release(Success(fakeResponse(points: 10, moves: 1)));
        final state = valueOf(await inFlight);

        // Assert
        expect(errorOf(early), PresentationErrors.busy);
        expect(pausedBeforeMoveEnded, 0);
        expect(game.setPaused.requests.map((r) => r.paused), [true]);
        expect(state.paused, isTrue);
        expect(state.scoreGained, 10);
        expect(state.moves, 1);
        expect(viewModel.state.paused, isTrue);
        expect(viewModel.state.busy, isFalse);
      },
    );

    test('should_pause_once_when_pause_arrives_twice_during_a_move', () async {
      // Arrange
      final game = FakeGame(setPaused: _answering(fakeResponse(paused: true)));
      final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
      final viewModel = await inPlay(game, gate);
      final inFlight = viewModel.play(const TapCell(0, 0));
      await viewModel.pause();
      await viewModel.pause();

      // Act
      gate.release(Success(fakeResponse()));
      await inFlight;

      // Assert
      expect(game.setPaused.calls, 1);
    });

    test('should_pause_once_when_pause_is_asked_again_while_pausing', () async {
      // Arrange
      final game = FakeGame();
      final gate = GatedCommand<SetPaused, FakeResponse>();
      final viewModel = _viewModel(
        game,
        useCases: game.useCases(pausesBy: gate),
      );
      await viewModel.start(const Optional.empty());
      final first = viewModel.pause();

      // Act
      final second = await viewModel.pause();
      gate.release(Success(fakeResponse(paused: true)));
      final state = valueOf(await first);

      // Assert
      expect(errorOf(second), PresentationErrors.busy);
      expect(gate.calls, 1);
      expect(state.paused, isTrue);
      expect(viewModel.state.busy, isFalse);
    });

    test(
      'should_not_pause_the_next_game_when_pause_is_asked_during_the_pause',
      () async {
        // Arrange
        final game = FakeGame();
        final move = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
        final pause = GatedCommand<SetPaused, FakeResponse>();
        final viewModel = _viewModel(
          game,
          useCases: game.useCases(movesBy: move, pausesBy: pause),
        );
        await viewModel.start(const Optional.empty());
        final inFlight = viewModel.play(const TapCell(0, 0));
        await viewModel.pause();
        move.release(Success(fakeResponse()));
        await Future<void>.delayed(Duration.zero);

        // Act
        final during = await viewModel.pause();
        pause.release(Success(fakeResponse(paused: true)));
        await inFlight;
        await viewModel.start(const Optional.empty());

        // Assert
        expect(errorOf(during), PresentationErrors.busy);
        expect(pause.calls, 1);
        expect(viewModel.state.paused, isFalse);
      },
    );

    test('should_not_pause_when_resume_cancels_the_pending_pause', () async {
      // Arrange
      final game = FakeGame(setPaused: _answering(fakeResponse(paused: true)));
      final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
      final viewModel = await inPlay(game, gate);
      final inFlight = viewModel.play(const TapCell(0, 0));
      await viewModel.pause();

      // Act
      final resume = await viewModel.resume();
      gate.release(Success(fakeResponse()));
      await inFlight;

      // Assert
      expect(errorOf(resume), PresentationErrors.busy);
      expect(game.setPaused.calls, 0);
      expect(viewModel.state.paused, isFalse);
    });

    test('should_pause_and_answer_rejection_when_the_move_fails', () async {
      // Arrange
      final rejection = AppError.rejected(
        const RejectionReason('cell-occupied'),
      );
      final game = FakeGame(setPaused: _answering(fakeResponse(paused: true)));
      final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
      final viewModel = await inPlay(game, gate);
      final inFlight = viewModel.play(const TapCell(0, 0));
      await viewModel.pause();

      // Act
      gate.release(Failure(rejection));
      final result = await inFlight;

      // Assert
      expect(errorOf(result), rejection);
      expect(game.setPaused.calls, 1);
      expect(viewModel.state.paused, isTrue);
      expect(viewModel.state.busy, isFalse);
    });

    test('should_pause_and_rethrow_when_the_move_throws', () async {
      // Arrange
      final game = FakeGame(setPaused: _answering(fakeResponse(paused: true)));
      final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
      final viewModel = await inPlay(game, gate);
      final inFlight = viewModel.play(const TapCell(0, 0));
      await viewModel.pause();

      // Act
      gate.releaseWithError(StateError('boom'));

      // Assert
      await expectLater(inFlight, throwsStateError);
      expect(game.setPaused.calls, 1);
      expect(viewModel.state.paused, isTrue);
      expect(viewModel.state.busy, isFalse);
    });

    test(
      'should_ignore_the_pause_failure_when_the_move_ended_the_game',
      () async {
        // Arrange
        final game = FakeGame(
          setPaused: _failing(const AppError.noActiveGame()),
        );
        final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
        final viewModel = await inPlay(game, gate);
        final inFlight = viewModel.play(const TapCell(0, 0));
        await viewModel.pause();

        // Act
        gate.release(
          Success(
            fakeResponse(
              outcome: GameOutcome.defeat,
              result: Optional.of(_result(GameOutcome.defeat)),
            ),
          ),
        );
        final state = valueOf(await inFlight);

        // Assert
        expect(state.finished, isTrue);
        expect(state.paused, isFalse);
        expect(viewModel.state.busy, isFalse);
      },
    );

    test('should_not_pause_a_later_move_when_pause_came_while_idle', () async {
      // Arrange
      final game = FakeGame(
        setPaused: _answering(fakeResponse(paused: true)),
        applyMove: _answering(fakeResponse(moves: 1)),
      );
      final viewModel = _viewModel(game);
      await viewModel.start(const Optional.empty());
      await viewModel.pause();
      await viewModel.resume();

      // Act
      await viewModel.play(const TapCell(0, 0));

      // Assert
      expect(game.setPaused.requests.map((r) => r.paused), [true, false]);
    });
  });

  group('GameViewModel animation', () {
    test('should_animate_the_turn_when_a_move_is_played', () async {
      // Arrange
      final started = fakeResponse();
      final played = fakeResponse(moves: 1, events: const [FakeEvent()]);
      final animations = FakeTurnAnimations();
      final viewModel = _viewModel(
        FakeGame(start: _answering(started), applyMove: _answering(played)),
        animations: animations,
      );
      await viewModel.start(const Optional.empty());

      // Act
      final state = valueOf(await viewModel.play(const TapCell(0, 0)));

      // Assert
      final turn = animations.turns.single;
      expect(turn.before, same(started.snapshot.state));
      expect(turn.events, played.events);
      expect(turn.after, same(played.snapshot.state));
      expect(
        state.animation,
        const Optional.of(TurnAnimation(length: Duration(milliseconds: 100))),
      );
    });

    test('should_not_animate_when_the_game_was_paused', () async {
      // Arrange
      final game = FakeGame(
        setPaused: _answering(fakeResponse(moves: 1, paused: true)),
      );
      final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
      final animations = FakeTurnAnimations();
      final viewModel = _viewModel(
        game,
        useCases: game.useCases(movesBy: gate),
        animations: animations,
      );
      await viewModel.start(const Optional.empty());
      final inFlight = viewModel.play(const TapCell(0, 0));
      await viewModel.pause();

      // Act
      gate.release(
        Success(fakeResponse(moves: 1, events: const [FakeEvent()])),
      );
      final state = valueOf(await inFlight);

      // Assert
      expect(state.paused, isTrue);
      expect(state.animation.isPresent, isFalse);
      expect(animations.turns, isEmpty);
    });

    test('should_forget_the_animation_when_the_move_is_undone', () async {
      // Arrange
      final viewModel = _viewModel(
        FakeGame(
          applyMove: _answering(
            fakeResponse(moves: 1, events: const [FakeEvent()]),
          ),
          undo: _answering(fakeResponse(moves: 2)),
        ),
        animations: FakeTurnAnimations(),
      );
      await viewModel.start(const Optional.empty());
      await viewModel.play(const TapCell(0, 0));

      // Act
      final state = valueOf(await viewModel.undo());

      // Assert
      expect(state.animation.isPresent, isFalse);
    });

    test('should_show_the_new_board_without_animation_when_the_move_before_was_not_saved', () async {
      // Arrange: the first move is played but not saved, so the screen
      // still shows the board before it
      final second = fakeResponse(
        points: 20,
        moves: 2,
        events: const [FakeEvent()],
      );
      final animations = FakeTurnAnimations();
      final viewModel = _viewModel(
        FakeGame(
          applyMove: ScriptedCommand([
            const Failure<FakeResponse, AppError>(
              AppError.storageUnavailable(),
            ),
            Success<FakeResponse, AppError>(second),
          ]),
        ),
        animations: animations,
      );
      await viewModel.start(const Optional.empty());
      await viewModel.play(const TapCell(0, 0));

      // Act
      final state = valueOf(await viewModel.play(const TapCell(1, 0)));

      // Assert
      expect(state.score, 20);
      expect(state.animation.isPresent, isFalse);
      expect(animations.turns, isEmpty);
      expect(state.busy, isFalse);
    });

    test('should_keep_the_same_animation_when_the_board_stays', () async {
      // Arrange
      final viewModel = _viewModel(
        FakeGame(
          applyMove: _answering(
            fakeResponse(moves: 1, trayCount: 2, events: const [FakeEvent()]),
          ),
        ),
        animations: FakeTurnAnimations(),
      );
      await viewModel.start(const Optional.empty());
      final played = valueOf(await viewModel.play(const TapCell(0, 0)));

      // Act
      viewModel.selectTrayItem(const Optional.of(1));

      // Assert
      expect(viewModel.state.animation, same(played.animation));
    });

    test('should_show_the_new_board_when_the_animation_fails', () async {
      // Arrange
      final viewModel = _viewModel(
        FakeGame(
          applyMove: _answering(
            fakeResponse(points: 10, moves: 1, events: const [FakeEvent()]),
          ),
        ),
        animations: _BrokenAnimations(),
      );
      await viewModel.start(const Optional.empty());

      // Act
      final state = valueOf(await viewModel.play(const TapCell(0, 0)));

      // Assert
      expect(state.moves, 1);
      expect(state.score, 10);
      expect(state.animation.isPresent, isFalse);
      expect(viewModel.state.busy, isFalse);
    });
  });

  group('GameViewModel allowed gestures', () {
    /// One cell, at the anchor.
    const oneCell = BoardView([CellView(q: 0, r: 0)]);

    /// One cell, next to the anchor: the anchor is not part of the item.
    const besideItsAnchor = BoardView([CellView(q: 1, r: 0)]);

    const atCentre = PlaceTrayItem(0, 0, 0);
    const beside = PlaceTrayItem(0, 1, 0);

    /// A game with one tray item, checked by [check].
    _ViewModel checkedBy(
      IQueryService<CheckMoves<FakeMove>, List<bool>> check, {
      FakeGame? game,
      BoardView trayShape = oneCell,
    }) {
      final fake =
          game ?? FakeGame(start: _answering(fakeResponse(trayCount: 1)));
      return _viewModel(
        fake,
        useCases: fake.useCases(checksBy: check),
        trayShape: trayShape,
      );
    }

    test('should_know_what_fits_when_a_game_starts', () async {
      // Arrange: only the centre is refused
      final viewModel = checkedBy(
        FakeMoveCheck((move) => move != const FakeMove(0, 0, fromTray: 0)),
      );

      // Act
      final state = valueOf(await viewModel.start(const Optional.empty()));

      // Assert
      expect(state.allowed.answerTo(atCentre), GestureAnswer.refused);
      expect(state.allowed.answerTo(beside), GestureAnswer.allowed);
      expect(state.allowed.refused, hasLength(1));
      expect(state.allowed.allowed, hasLength(6));
    });

    test('should_ask_about_every_item_when_the_tray_has_several', () async {
      // Arrange
      final check = FakeMoveCheck((_) => true);
      final viewModel = checkedBy(
        check,
        game: FakeGame(start: _answering(fakeResponse(trayCount: 3))),
      );

      // Act
      await viewModel.start(const Optional.empty());

      // Assert: three items on seven cells, each asked once
      expect(check.checks.single, hasLength(21));
      expect(check.checks.single.toSet(), hasLength(21));
    });

    test(
      'should_ask_about_anchors_off_the_board_when_an_item_reaches_it',
      () async {
        // Arrange
        final viewModel = checkedBy(
          FakeMoveCheck((_) => true),
          trayShape: besideItsAnchor,
        );

        // Act
        final state = valueOf(await viewModel.start(const Optional.empty()));

        // Assert: from (-2, 0) the item lands on (-1, 0); from (1, 0) it
        // lands outside
        expect(
          state.allowed.answerTo(const PlaceTrayItem(0, -2, 0)),
          GestureAnswer.allowed,
        );
        expect(state.allowed.answerTo(beside), GestureAnswer.unknown);
      },
    );

    test('should_not_ask_when_no_gesture_is_a_move', () async {
      // Arrange: no tray item, and the fake game ignores swipes
      final check = FakeMoveCheck((_) => true);
      final viewModel = checkedBy(check, game: FakeGame());

      // Act
      final state = valueOf(await viewModel.start(const Optional.empty()));

      // Assert
      expect(check.checks, isEmpty);
      expect(
        state.allowed.answerTo(const Swipe.sixth(0)),
        GestureAnswer.unknown,
      );
    });

    test('should_know_again_when_a_move_is_played', () async {
      // Arrange
      var answer = true;
      final viewModel = checkedBy(
        FakeMoveCheck((_) => answer),
        game: FakeGame(
          start: _answering(fakeResponse(trayCount: 1)),
          applyMove: _answering(fakeResponse(trayCount: 1, moves: 1)),
        ),
      );
      final started = valueOf(await viewModel.start(const Optional.empty()));
      answer = false;

      // Act
      final played = valueOf(await viewModel.play(atCentre));

      // Assert
      expect(started.allowed.answerTo(beside), GestureAnswer.allowed);
      expect(played.allowed.answerTo(beside), GestureAnswer.refused);
    });

    test('should_be_unknown_when_the_game_is_paused_or_over', () async {
      // Arrange
      final check = FakeMoveCheck((_) => true);
      final viewModel = checkedBy(
        check,
        game: FakeGame(
          start: _answering(fakeResponse(trayCount: 1, paused: true)),
          applyMove: _answering(
            fakeResponse(
              trayCount: 1,
              outcome: GameOutcome.defeat,
              result: Optional.of(_result(GameOutcome.defeat)),
            ),
          ),
        ),
      );

      // Act
      final paused = valueOf(await viewModel.start(const Optional.empty()));
      final over = valueOf(await viewModel.play(atCentre));

      // Assert
      expect(paused.allowed.answerTo(beside), GestureAnswer.unknown);
      expect(over.allowed.answerTo(beside), GestureAnswer.unknown);
      expect(check.checks, isEmpty);
    });

    test('should_be_unknown_when_the_check_fails', () async {
      // Arrange
      final viewModel = checkedBy(
        ScriptedCommand.answering(const Failure(AdapterErrors.unexpected)),
      );

      // Act
      final state = valueOf(await viewModel.start(const Optional.empty()));

      // Assert
      expect(state.panel.tray.items, hasLength(1));
      expect(state.allowed.answerTo(atCentre), GestureAnswer.unknown);
      expect(viewModel.state.busy, isFalse);
    });

    test('should_stop_being_busy_when_the_check_throws', () async {
      // Arrange
      final viewModel = checkedBy(
        ScriptedCommand.throwing(StateError('boom')),
        game: FakeGame(
          start: _answering(fakeResponse(trayCount: 1)),
          applyMove: _answering(fakeResponse(trayCount: 1, moves: 1)),
        ),
      );
      await viewModel.start(const Optional.empty());

      // Act
      final state = valueOf(await viewModel.play(atCentre));

      // Assert
      expect(state.moves, 1);
      expect(state.allowed.answerTo(beside), GestureAnswer.unknown);
      expect(viewModel.state.busy, isFalse);
    });

    test('should_be_unknown_when_an_action_fails', () async {
      // Arrange
      final viewModel = checkedBy(
        FakeMoveCheck((_) => false),
        game: FakeGame(
          start: _answering(fakeResponse(trayCount: 1)),
          applyMove: _failing(const AppError.storageUnavailable()),
        ),
      );
      await viewModel.start(const Optional.empty());

      // Act
      await viewModel.play(atCentre);

      // Assert
      expect(viewModel.state.allowed.answerTo(atCentre), GestureAnswer.unknown);
      expect(viewModel.state.busy, isFalse);
    });

    test('should_keep_what_fits_when_the_game_refuses_a_move', () async {
      // Arrange
      final viewModel = checkedBy(
        FakeMoveCheck((_) => true),
        game: FakeGame(
          start: _answering(fakeResponse(trayCount: 1)),
          applyMove: _failing(
            AppError.rejected(const RejectionReason('cell-occupied')),
          ),
        ),
      );
      await viewModel.start(const Optional.empty());

      // Act
      await viewModel.play(const TapCell(0, 0));

      // Assert
      expect(viewModel.state.allowed.answerTo(beside), GestureAnswer.allowed);
    });

    test('should_keep_what_fits_when_a_tray_item_is_selected', () async {
      // Arrange
      final viewModel = checkedBy(FakeMoveCheck((_) => true));
      await viewModel.start(const Optional.empty());

      // Act
      viewModel.selectTrayItem(const Optional.of(0));

      // Assert
      expect(viewModel.state.allowed.answerTo(beside), GestureAnswer.allowed);
    });

    test('should_pause_when_the_app_hides_while_moves_are_checked', () async {
      // Arrange
      final check = GatedCommand<CheckMoves<FakeMove>, List<bool>>();
      final game = FakeGame(
        start: _answering(fakeResponse(trayCount: 1)),
        setPaused: _answering(fakeResponse(trayCount: 1, paused: true)),
      );
      final viewModel = checkedBy(check, game: game);
      final starting = viewModel.start(const Optional.empty());
      await Future<void>.delayed(Duration.zero);
      final askedBeforePause = check.calls;

      // Act
      final early = await viewModel.pause();
      check.release(Success(List.filled(7, true)));
      final state = valueOf(await starting);

      // Assert
      expect(askedBeforePause, 1);
      expect(errorOf(early), PresentationErrors.busy);
      expect(game.setPaused.requests.map((r) => r.paused), [true]);
      expect(state.paused, isTrue);
      expect(state.allowed.answerTo(atCentre), GestureAnswer.unknown);
      expect(viewModel.state.busy, isFalse);
    });
  });

  group('GameViewModel idle hint', () {
    test('should_give_the_hint_of_what_the_game_allows_when_asked', () async {
      // Arrange: one item, only the cells of column 0 are allowed
      final hints = _RecordingHints();
      final game = FakeGame(start: _answering(fakeResponse(trayCount: 1)));
      final viewModel = _viewModel(
        game,
        useCases: game.useCases(checksBy: FakeMoveCheck((move) => move.q == 0)),
        hints: hints,
        trayShape: const BoardView([CellView(q: 0, r: 0)]),
      );
      await viewModel.start(const Optional.empty());

      // Act
      final hint = viewModel.idleHint();

      // Assert
      expect(hint, const IdleHint(wiggle: Optional.of(0)));
      final allowed = hints.asked.single;
      expect(
        allowed.answerTo(const PlaceTrayItem(0, 0, 1)),
        GestureAnswer.allowed,
      );
      expect(
        allowed.answerTo(const PlaceTrayItem(0, 1, 0)),
        GestureAnswer.refused,
      );
    });

    test('should_work_nothing_out_when_nobody_asks', () async {
      // Arrange
      final hints = _RecordingHints();
      final viewModel = _viewModel(FakeGame(), hints: hints);

      // Act
      await viewModel.start(const Optional.empty());
      await viewModel.play(const TapCell(0, 0));

      // Assert
      expect(hints.asked, isEmpty);
    });

    test('should_give_no_hint_when_no_game_is_loaded', () {
      // Arrange
      final hints = _RecordingHints();
      final viewModel = _viewModel(FakeGame(), hints: hints);

      // Act
      final hint = viewModel.idleHint();

      // Assert
      expect(hint, IdleHint.none);
      expect(hints.asked, isEmpty);
    });

    test('should_give_no_hint_when_an_action_is_running', () async {
      // Arrange
      final hints = _RecordingHints();
      final game = FakeGame();
      final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
      final viewModel = _viewModel(
        game,
        useCases: game.useCases(movesBy: gate),
        hints: hints,
      );
      await viewModel.start(const Optional.empty());
      final inFlight = viewModel.play(const TapCell(0, 0));

      // Act
      final hint = viewModel.idleHint();
      gate.release(Success(fakeResponse(moves: 1)));
      await inFlight;

      // Assert
      expect(hint, IdleHint.none);
      expect(hints.asked, isEmpty);
    });

    test('should_give_no_hint_when_the_game_is_paused', () async {
      // Arrange
      final hints = _RecordingHints();
      final viewModel = _viewModel(
        FakeGame(setPaused: _answering(fakeResponse(paused: true))),
        hints: hints,
      );
      await viewModel.start(const Optional.empty());
      await viewModel.pause();

      // Act
      final hint = viewModel.idleHint();

      // Assert
      expect(hint, IdleHint.none);
      expect(hints.asked, isEmpty);
    });

    test('should_give_no_hint_when_the_game_is_over', () async {
      // Arrange
      final hints = _RecordingHints();
      final viewModel = _viewModel(
        FakeGame(start: _answering(fakeResponse(outcome: GameOutcome.defeat))),
        hints: hints,
      );
      await viewModel.start(const Optional.empty());

      // Act
      final hint = viewModel.idleHint();

      // Assert
      expect(hint, IdleHint.none);
      expect(hints.asked, isEmpty);
    });

    test('should_give_no_hint_when_the_mapper_fails', () async {
      // Arrange
      final viewModel = _viewModel(FakeGame(), hints: _BrokenHints());
      await viewModel.start(const Optional.empty());

      // Act
      final hint = viewModel.idleHint();

      // Assert
      expect(hint, IdleHint.none);
    });
  });

  group('GameViewModel lifecycle', () {
    test('should_notify_nobody_when_disposed_while_action_in_flight', () async {
      // Arrange
      final game = FakeGame();
      final gate = GatedCommand<ApplyMove<FakeMove>, FakeResponse>();
      final viewModel = _viewModel(
        game,
        useCases: game.useCases(movesBy: gate),
      );
      await viewModel.start(const Optional.empty());
      var notifications = 0;
      viewModel.addListener(() => notifications++);
      final inFlight = viewModel.play(const TapCell(0, 0));
      final afterBusy = notifications;

      // Act
      viewModel.dispose();
      gate.release(Success(fakeResponse()));
      await inFlight;

      // Assert
      expect(afterBusy, 1);
      expect(notifications, afterBusy);
    });

    test('should_start_with_the_empty_screen_when_nothing_is_loaded', () {
      // Arrange
      final descriptor = fakeDescriptor(timed: true);

      // Act
      final viewModel = _viewModel(FakeGame(), descriptor: descriptor);

      // Assert
      expect(viewModel.state.gameId, fakeGameId);
      expect(viewModel.state.board.cells, isEmpty);
      expect(viewModel.state.playedTime, const Optional.of(Duration.zero));
      expect(viewModel.state.busy, isFalse);
    });
  });
}
