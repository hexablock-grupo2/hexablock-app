import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// What the screen needs to draw a game, as immutable values: never the
/// `GameSession` itself, so nothing outside the use cases can change it.
///
/// The game commands answer with it, and so does the query of the active
/// game.
@immutable
final class ActiveGameResponse<TState> {
  const ActiveGameResponse({
    required this.levelId,
    required this.snapshot,
    required this.paused,
    required this.playedTime,
    required this.canUndo,
    required this.canRedo,
    required this.result,
    this.events = const [],
  });

  /// The level being played, or empty for the endless variants.
  final Optional<LevelId> levelId;

  /// The board, score, outcome, moves and undos after the last command.
  final GameSnapshot<TState> snapshot;

  /// Whether the game is paused. A restored game starts paused.
  final bool paused;

  /// Time played, or empty when the variant has no stopwatch.
  final Optional<Duration> playedTime;

  /// Whether undo would do something now.
  final bool canUndo;

  /// Whether redo would do something now.
  final bool canRedo;

  /// How the game ended, or empty while it goes on. When present, the
  /// result is already in the progress and the saved game is deleted.
  final Optional<GameResult> result;

  /// What happened in the turn, in order. Empty when no move was played,
  /// such as after an undo or a pause.
  final List<GameEvent> events;
}
