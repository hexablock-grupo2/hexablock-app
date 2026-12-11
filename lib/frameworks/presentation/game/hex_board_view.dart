import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../rendering/ending_board_painter.dart';
import '../../rendering/hex_board_painter.dart';
import '../../rendering/hex_layout.dart';
import '../../rendering/idle_hint_painter.dart';
import '../../rendering/outline_painter.dart';
import '../../rendering/swipe_angle.dart';
import '../../theme/hexa_theme.dart';
import 'carried_piece.dart';
import 'idle_hint_layer.dart';
import 'piece_drag.dart';
import 'turn_animator.dart';

/// The board of every variant: it draws [board] and the turns played on it
/// with a [TurnAnimator], outlines where a carried piece would land, and turns
/// taps and swipes into gestures. It never asks which variant it shows; the
/// variant's gesture mapper decides which gestures are moves.
class HexBoardView extends StatefulWidget {
  const HexBoardView({
    super.key,
    required this.board,
    required this.drag,
    required this.onGesture,
    required this.onCue,
    this.animation = const Optional.empty(),
    this.points = 0,
    this.onTurnShown = _ignore,
    this.ending = const Optional.empty(),
    this.enabled = true,
  });

  static void _ignore() {}

  /// How far a finger goes to swipe the board, in logical pixels.
  static const double swipeDistance = 34;

  final BoardView board;

  /// The tray item that the player may be carrying over the board.
  final PieceDrag drag;

  /// Receives the gesture the player made.
  final void Function(BoardGesture gesture) onGesture;

  /// How the last turn is shown, and the points it won.
  final Optional<TurnAnimation> animation;
  final int points;

  /// Called when a sound of the animation is due.
  final void Function(SoundCue cue) onCue;

  /// Called once when the animation of a turn has ended.
  final VoidCallback onTurnShown;

  /// How the game ended, if it did.
  final Optional<BoardEnding> ending;

  /// Whether the board reacts to the player; it does not while the game waits.
  final bool enabled;

  @override
  State<HexBoardView> createState() => HexBoardViewState();
}

class HexBoardViewState extends State<HexBoardView>
    with SingleTickerProviderStateMixin {
  final _animator = GlobalKey<TurnAnimatorState>();

  /// How far the last finger that went down has gone, until it swipes.
  Optional<Offset> _swiped = const Optional.empty();

  late final AnimationController _nudge;

  /// How far the pieces are nudged, in hexagon sizes.
  Offset _nudgeTo = Offset.zero;

  @override
  void initState() {
    super.initState();
    _nudge = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      animationBehavior: AnimationBehavior.preserve,
    );
  }

  @override
  void dispose() {
    _nudge.dispose();
    super.dispose();
  }

  /// Pushes the pieces a little the way of a swipe and back: they cannot move
  /// that way.
  void nudge(Swipe swipe) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    final sixth = (swipe.angleRadians / Swipe.sixthOfATurn).round();
    _nudgeTo = Offset.fromDirection(sixth * Swipe.sixthOfATurn, 0.2);
    unawaited(_nudge.forward(from: 0));
  }

  /// Ends the animation of the last turn. A move must do it before it is
  /// played.
  void finishTurn() => _animator.currentState?.finish();

  /// Whether a turn is being shown.
  bool get isAnimating => _animator.currentState?.isAnimating ?? false;

  /// Where the cells are on the screen.
  Optional<HexLayout> get layoutOnScreen {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) {
      return const Optional.empty();
    }
    final layout = HexBoardPainter.layoutFor(widget.board, box.size);
    return Optional.of(
      HexLayout(size: layout.size, origin: box.localToGlobal(layout.origin)),
    );
  }

  /// Plays a swipe once the finger is far enough from where it went down, so
  /// only one for each time it does. Adding up each [step] ignores another
  /// finger that rests on the board.
  void _swipeBy(Offset step) {
    if (_swiped case Present(value: final before)) {
      final way = before + step;
      if (widget.enabled && way.distance >= HexBoardView.swipeDistance) {
        _swiped = const Optional.empty();
        widget.onGesture(Swipe(swipeAngleOf(way)));
      } else {
        _swiped = Optional.of(way);
      }
    }
  }

  /// The outline of the cells where the carried piece would land.
  Widget _outline(HexLayout layout, HexaTheme tokens) =>
      switch (widget.drag.piece) {
        Present(value: CarriedPiece(:final landing))
            when widget.drag.showsLanding =>
          CustomPaint(
            painter: OutlinePainter(
              centers: [
                for (final (q, r) in landing.cells) layout.centerOf(q, r),
              ],
              cellSize: layout.size,
              fits: landing.fits,
              cues: tokens.cues,
            ),
          ),
        _ => const SizedBox.shrink(),
      };

  /// What the idle hint points at, while it shows.
  Widget _hint(HexLayout layout, HexaTheme tokens) {
    final hint = IdleHintScope.maybeOf(context);
    if (hint == null) {
      return const SizedBox.shrink();
    }
    final calm = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: hint,
      builder: (context, _) => hint.isShowing
          ? IgnorePointer(
              child: CustomPaint(
                key: const ValueKey('idle-hint'),
                painter: IdleHintPainter(
                  glow: hint.shown.glow,
                  swipes: hint.shown.swipes,
                  layout: layout,
                  cells: [
                    for (final cell in widget.board.cells) (cell.q, cell.r),
                  ],
                  cues: tokens.cues,
                  opacity: hint.opacity,
                  progress: hint.progress,
                  calm: calm,
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final board = widget.board;
    final filled = HexBoardPainter.filledCellsOf(board).length;
    return Semantics(
      label: l10n.gameBoardLabel,
      value: l10n.gameBoardSummary(filled, board.cells.length),
      // What is built again inside a LayoutBuilder makes all of it paint again:
      // it stops here, so a carried piece only paints the board again.
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            // The same layout the painter computes, so taps hit the drawn cells.
            final layout = HexBoardPainter.layoutFor(board, size);
            return Listener(
              onPointerDown: (_) => _swiped = const Optional.of(Offset.zero),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: widget.enabled
                    ? (details) {
                        final hex = HexBoardPainter.cellAt(
                          board,
                          layout,
                          details.localPosition,
                        );
                        if (hex != null) {
                          widget.onGesture(TapCell(hex.$1, hex.$2));
                        }
                      }
                    : null,
                // The first update tells the whole way since the finger went
                // down.
                dragStartBehavior: DragStartBehavior.down,
                onPanUpdate: (details) => _swipeBy(details.delta),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ListenableBuilder(
                      listenable: _nudge,
                      builder: (context, _) => TurnAnimator(
                        key: _animator,
                        board: board,
                        size: size,
                        animation: widget.animation,
                        points: widget.points,
                        onCue: widget.onCue,
                        onEnd: widget.onTurnShown,
                        ending: widget.ending,
                        nudge: _nudge.isAnimating
                            ? _nudgeTo * math.sin(math.pi * _nudge.value)
                            : Offset.zero,
                      ),
                    ),
                    ListenableBuilder(
                      listenable: widget.drag,
                      builder: (context, _) => _outline(layout, tokens),
                    ),
                    _hint(layout, tokens),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
