// Presentation contract of the single generic game screen. It has every
// field of the v0 `GameScreenState` (board, score, moves, playedTime,
// timerRunning, paused, finished, canUndo, canRedo) plus, in the same style,
// the data the screens of the statement mockups need (HUD, tray, message,
// capabilities, result). Everything that differs between variants arrives
// here as data, so the screen never asks which variant it shows.

import '../board_view.dart';
import '../result/game_result_view.dart';

/// Kind of a HUD value; the screen translates the label by kind.
enum HudStatKind { score, best, level, pieces, goals, moves }

/// One HUD value, for example `PUNTOS 4 820` or `PIEZAS 2/5`.
final class HudStat {
  const HudStat(this.kind, this.value, {this.total});

  final HudStatKind kind;
  final int value;

  /// Shown as `value/total` when not null.
  final int? total;
}

/// What the tray at the bottom offers; only changes its title.
enum TrayKind { pieces, nextStack, nextTiles }

/// One piece, stack or tile offered in the tray.
final class TrayItemView {
  const TrayItemView({required this.shape, this.selected = false});

  final BoardView shape;
  final bool selected;
}

/// Kind of the yellow message above the board.
enum GameMessageKind { pointsGained, merged, goalReached }

/// The last notable event, for example `+300` or `32 + 32 = 64`.
final class GameMessage {
  const GameMessage(this.kind, {this.amount = 0, this.detail = ''});

  final GameMessageKind kind;
  final int amount;

  /// Data shown as is (for example a merge equation), never prose.
  final String detail;
}

enum GameOutcomeView { inProgress, victory, defeat }

final class GameScreenState {
  const GameScreenState({
    required this.board,
    required this.hud,
    required this.tray,
    required this.trayKind,
    this.score = 0,
    this.moves = 0,
    this.playedTime,
    this.timerRunning = false,
    this.message,
    this.showUndo = false,
    this.showRedo = false,
    this.canUndo = false,
    this.canRedo = false,
    this.paused = false,
    this.outcome = GameOutcomeView.inProgress,
    this.result,
  });

  final BoardView board;
  final List<HudStat> hud;
  final List<TrayItemView> tray;
  final TrayKind trayKind;

  /// v0 fields.
  final int score;
  final int moves;

  /// Time played; null for variants that are not timed.
  final Duration? playedTime;
  final bool timerRunning;

  final GameMessage? message;

  /// Whether the variant supports undo/redo at all (statement §1.5 table).
  final bool showUndo;
  final bool showRedo;

  /// Whether undo/redo is possible right now.
  final bool canUndo;
  final bool canRedo;
  final bool paused;
  final GameOutcomeView outcome;

  /// Set when [outcome] is not [GameOutcomeView.inProgress].
  final GameResultView? result;

  /// v0 `finished`: the game ended in a victory or a defeat.
  bool get finished => outcome != GameOutcomeView.inProgress;
}
