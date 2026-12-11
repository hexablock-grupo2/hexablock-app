import 'dart:async';
import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../rendering/ending_board_painter.dart';
import '../../rendering/hex_board_painter.dart';
import '../../rendering/hex_layout.dart';
import '../../rendering/outline_painter.dart';
import '../../rendering/swipe_angle.dart';
import '../../theme/hexa_theme.dart';
import 'landing.dart';
import 'turn_animator.dart';

/// The board of every variant: it draws [board] and the turns played on it
/// with a [TurnAnimator] and turns taps, swipes and dropped tray items into
/// gestures. A gesture ends the animation that is playing. It never asks
/// which variant it shows; the variant's gesture mapper decides which
/// gestures are moves.
class HexBoardView extends StatefulWidget {
  const HexBoardView({
    super.key,
    required this.board,
    required this.onGesture,
    required this.onDrop,
    required this.onCue,
    this.animation = const Optional.empty(),
    this.points = 0,
    this.onTurnShown = _ignore,
    this.ending = const Optional.empty(),
    this.enabled = true,
    this.trayShapes = const [],
    this.allowed = const AllowedGestures(),
  });

  static void _ignore() {}

  /// How far a finger goes to swipe the board, in logical pixels.
  static const double swipeDistance = 34;

  final BoardView board;

  /// Receives the gesture the player made.
  final void Function(BoardGesture gesture) onGesture;

  /// Called when a tray item is let go over the board.
  final void Function(Landing landing) onDrop;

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

  /// The shapes of the tray items, by index, as offsets from the cell they
  /// are dropped on. While one is dragged over the board, the cells it would
  /// cover are outlined.
  final List<BoardView> trayShapes;

  /// What the game would say to each gesture.
  final AllowedGestures allowed;

  @override
  State<HexBoardView> createState() => HexBoardViewState();
}

class HexBoardViewState extends State<HexBoardView>
    with SingleTickerProviderStateMixin {
  final _animator = GlobalKey<TurnAnimatorState>();

  /// Where the tray item being dragged over the board would land.
  Optional<Landing> _landing = const Optional.empty();

  /// Where the finger that may swipe went down, until it swipes.
  Optional<Offset> _swipeStart = const Optional.empty();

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

  void _play(BoardGesture gesture) {
    _animator.currentState?.finish();
    widget.onGesture(gesture);
  }

  /// Plays a swipe once the finger is far enough from where it went down, so
  /// only one for each time it does.
  void _swipeTo(Offset finger) {
    if (_swipeStart case Present(value: final start)) {
      final way = finger - start;
      if (widget.enabled && way.distance >= HexBoardView.swipeDistance) {
        _swipeStart = const Optional.empty();
        _play(Swipe(swipeAngleOf(way)));
      }
    }
  }

  void _show(Optional<Landing> landing) {
    if (_landing != landing) {
      setState(() => _landing = landing);
    }
  }

  /// Where the dragged item lands when the finger is at [point].
  Optional<Landing> _landingAt(
    DragTargetDetails<int> details,
    Offset point,
    HexLayout layout,
  ) => details.data < widget.trayShapes.length
      ? Optional.of(
          Landing.at(
            point,
            index: details.data,
            shape: widget.trayShapes[details.data],
            board: widget.board,
            layout: layout,
            allowed: widget.allowed,
          ),
        )
      : const Optional.empty();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final board = widget.board;
    final filled = board.cells
        .where(
          (cell) =>
              cell.color.isPresent ||
              cell.label.isPresent ||
              cell.layers.isNotEmpty,
        )
        .length;
    return Semantics(
      label: l10n.gameBoardLabel,
      value: l10n.gameBoardSummary(filled, board.cells.length),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          // The same layout the painter computes, so taps hit the drawn cells.
          final layout = HexBoardPainter.layoutFor(board, size);
          return DragTarget<int>(
            onWillAcceptWithDetails: (_) => widget.enabled,
            onMove: (details) {
              final box = context.findRenderObject()! as RenderBox;
              _show(
                _landingAt(details, box.globalToLocal(details.offset), layout),
              );
            },
            onLeave: (_) => _show(const Optional.empty()),
            onAcceptWithDetails: (details) {
              _show(const Optional.empty());
              final box = context.findRenderObject()! as RenderBox;
              final point = box.globalToLocal(details.offset);
              if (_landingAt(details, point, layout) case Present(
                :final value,
              )) {
                _animator.currentState?.finish();
                widget.onDrop(value);
              }
            },
            builder: (context, candidates, rejected) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: widget.enabled
                  ? (details) {
                      final hex = HexBoardPainter.cellAt(
                        board,
                        layout,
                        details.localPosition,
                      );
                      if (hex != null) {
                        _play(TapCell(hex.$1, hex.$2));
                      }
                    }
                  : null,
              onPanDown: (details) =>
                  _swipeStart = Optional.of(details.localPosition),
              onPanStart: (details) => _swipeTo(details.localPosition),
              onPanUpdate: (details) => _swipeTo(details.localPosition),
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
                  if (_landing case Present(value: final landing)
                      when landing.isShown)
                    CustomPaint(
                      painter: OutlinePainter(
                        centers: [
                          for (final (q, r) in landing.cells)
                            layout.centerOf(q, r),
                        ],
                        cellSize: layout.size,
                        fits: landing.fits,
                        cues: tokens.cues,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
