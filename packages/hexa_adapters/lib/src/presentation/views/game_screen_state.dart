import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../../catalog/variant_descriptor.dart';
import 'allowed_gestures.dart';
import 'board_view.dart';
import 'game_message_view.dart';
import 'panel_view.dart';
import 'turn_animation.dart';

/// Everything the single game screen draws, for any variant.
///
/// The view model has no timer. While [timerRunning], the screen shows
/// `playedTime + (now - capturedAt)` with its own ticker.
@immutable
final class GameScreenState {
  const GameScreenState({
    required this.gameId,
    required this.levelId,
    required this.board,
    required this.panel,
    required this.selectedTray,
    required this.score,
    required this.scoreGained,
    required this.moves,
    required this.playedTime,
    required this.capturedAt,
    required this.timerRunning,
    required this.paused,
    required this.outcome,
    required this.canUndo,
    required this.canRedo,
    required this.showUndo,
    required this.showRedo,
    required this.busy,
    required this.message,
    required this.result,
    this.animation = const Optional.empty(),
    this.allowed = const AllowedGestures(),
  });

  /// The screen of [variant] before any game is loaded, at [now].
  factory GameScreenState.initial(VariantDescriptor variant, DateTime now) =>
      GameScreenState(
        gameId: variant.gameId,
        levelId: const Optional.empty(),
        board: BoardView.empty,
        panel: PanelView.empty,
        selectedTray: const Optional.empty(),
        score: 0,
        scoreGained: 0,
        moves: 0,
        playedTime: variant.timed
            ? const Optional.of(Duration.zero)
            : const Optional.empty(),
        capturedAt: now,
        timerRunning: false,
        paused: false,
        outcome: GameOutcome.inProgress,
        canUndo: false,
        canRedo: false,
        showUndo: variant.hasUndo,
        showRedo: variant.hasRedo,
        busy: false,
        message: const Optional.empty(),
        result: const Optional.empty(),
      );

  final GameId gameId;

  /// The level being played, or empty for the endless variants.
  final Optional<LevelId> levelId;

  final BoardView board;

  /// The tray and the HUD values.
  final PanelView panel;

  /// The index of the tray item the player picked, if any.
  final Optional<int> selectedTray;

  final int score;

  /// Points won by the last move, as raw data. The screen floats them as a
  /// `+N` over the board.
  final int scoreGained;

  final int moves;

  /// Time played when the state was taken, or empty when the variant has no
  /// stopwatch.
  final Optional<Duration> playedTime;

  /// When [playedTime] was taken.
  final DateTime capturedAt;

  final bool timerRunning;
  final bool paused;
  final GameOutcome outcome;

  /// Whether undo or redo would do something now.
  final bool canUndo;
  final bool canRedo;

  /// Whether the variant has undo or redo at all.
  final bool showUndo;
  final bool showRedo;

  /// Whether an action is still running.
  final bool busy;

  /// The message above the board, if any. Only the generic game view model
  /// fills it, from the difference between the previous state and this one
  /// (for example `message.pointsGained`); the variant's mappers never do.
  /// It is the only thing the screen renders above the board.
  final Optional<GameMessageView> message;

  /// How the game ended, once it has.
  final Optional<GameResult> result;

  /// How the turn just played is shown, or empty when there is none, such as
  /// after an undo or a pause. It stays until the next action ends, and two
  /// turns may look the same, so a new turn is a different object.
  final Optional<TurnAnimation> animation;

  /// What the game would say to each gesture on [board]. While [busy] it is
  /// still about the board being shown, not about the one to come.
  final AllowedGestures allowed;

  /// Whether the game ended in a victory or a defeat.
  bool get finished => outcome != GameOutcome.inProgress;

  /// A copy with the given values changed. A value left out keeps the
  /// current one.
  GameScreenState copyWith({
    PanelView? panel,
    Optional<int>? selectedTray,
    bool? busy,
    AllowedGestures? allowed,
  }) => GameScreenState(
    gameId: gameId,
    levelId: levelId,
    board: board,
    panel: panel ?? this.panel,
    selectedTray: selectedTray ?? this.selectedTray,
    score: score,
    scoreGained: scoreGained,
    moves: moves,
    playedTime: playedTime,
    capturedAt: capturedAt,
    timerRunning: timerRunning,
    paused: paused,
    outcome: outcome,
    canUndo: canUndo,
    canRedo: canRedo,
    showUndo: showUndo,
    showRedo: showRedo,
    busy: busy ?? this.busy,
    message: message,
    result: result,
    animation: animation,
    allowed: allowed ?? this.allowed,
  );
}
