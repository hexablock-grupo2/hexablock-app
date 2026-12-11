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

  /// Below this speed a drag is not a swipe (logical pixels per second).
  static const double minSwipeSpeed = 200;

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
  State<HexBoardView> createState() => _HexBoardViewState();
}

class _HexBoardViewState extends State<HexBoardView> {
  final _animator = GlobalKey<TurnAnimatorState>();

  /// Where the tray item being dragged over the board would land.
  Optional<Landing> _landing = const Optional.empty();

  void _play(BoardGesture gesture) {
    _animator.currentState?.finish();
    widget.onGesture(gesture);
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
              onPanEnd: widget.enabled
                  ? (details) {
                      final velocity = details.velocity.pixelsPerSecond;
                      if (velocity.distance >= HexBoardView.minSwipeSpeed) {
                        _play(Swipe(swipeAngleOf(velocity)));
                      }
                    }
                  : null,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TurnAnimator(
                    key: _animator,
                    board: board,
                    size: size,
                    animation: widget.animation,
                    points: widget.points,
                    onCue: widget.onCue,
                    onEnd: widget.onTurnShown,
                    ending: widget.ending,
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
