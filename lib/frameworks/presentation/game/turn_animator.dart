import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../rendering/animated_board_painter.dart';
import '../../rendering/cell_painter.dart';
import '../../rendering/ending_board_painter.dart';
import '../../rendering/hex_board_painter.dart';
import '../../theme/hexa_theme.dart';
import 'floating_points.dart';

/// Draws the board and plays the animation of each turn over it.
///
/// An animation only shows how the game came to [board]: it never holds the
/// state of the game, so it can end at any time.
class TurnAnimator extends StatefulWidget {
  const TurnAnimator({
    super.key,
    required this.board,
    required this.size,
    required this.animation,
    required this.points,
    required this.onCue,
    required this.onEnd,
    this.ending = const Optional.empty(),
    this.nudge = Offset.zero,
  });

  /// The real board: the one after the turn.
  final BoardView board;

  /// The room for the board.
  final Size size;

  /// How the last turn is shown. A new object starts a new animation; one
  /// that is already there when the screen opens was seen before.
  final Optional<TurnAnimation> animation;

  /// The points of the turn, shown where the animation says. With 0 nothing
  /// is shown.
  final int points;

  /// Called when a sound of the animation is due.
  final void Function(SoundCue cue) onCue;

  /// Called once when the animation of a turn ends or is cut short by
  /// [TurnAnimatorState.finish]; not when the game moved on without it.
  final VoidCallback onEnd;

  /// How the game ended, if it did: shown once its last turn was.
  final Optional<BoardEnding> ending;

  /// How far the pieces are pushed from their cells, in hexagon sizes.
  final Offset nudge;

  @override
  State<TurnAnimator> createState() => TurnAnimatorState();
}

class TurnAnimatorState extends State<TurnAnimator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  late final AppLifecycleListener _lifecycle;

  /// How long ago the animation started.
  late Animation<Duration> _time;

  /// The turn being shown, and the board before it.
  TurnAnimation _turn = TurnAnimation.none;
  BoardView _before = BoardView.empty;

  /// The sounds still to be heard, the next one first.
  List<SoundCue> _cues = [];

  /// Where the points will appear, while they have not.
  Optional<PointsSpot> _nextPoints = const Optional.empty();

  /// The points floating over the board.
  Optional<_ShownPoints> _points = const Optional.empty();

  /// Whether the end of the turn was told.
  bool _ended = true;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      // With the phone's "remove animations" a normal one runs 20 times
      // faster, and so would the sounds. The painter removes the motion.
      animationBehavior: AnimationBehavior.preserve,
    );
    _time = _timeUntil(Duration.zero);
    _clock
      ..addListener(_onTime)
      ..addStatusListener((status) {
        if (status.isCompleted) {
          setState(() {});
        }
      });
    // Time does not stop while the app is hidden: without this, every sound
    // left would be heard at once when it comes back.
    _lifecycle = AppLifecycleListener(onHide: finish);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(TurnAnimator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(widget.animation, oldWidget.animation)) {
      return;
    }
    _stop();
    switch (widget.animation) {
      case Present(value: final turn):
        _start(turn, oldWidget.board);
      case Empty():
        _points = const Optional.empty();
    }
  }

  /// Whether a turn is being shown.
  bool get isAnimating => _clock.isAnimating;

  /// Shows the real board now. The sounds that were left are not heard.
  void finish() {
    if (!_clock.isAnimating) {
      return;
    }
    final told = _ended;
    setState(_stop);
    if (!told) {
      widget.onEnd();
    }
  }

  void _stop() {
    _cues = [];
    _nextPoints = const Optional.empty();
    _ended = true;
    _clock
      ..stop()
      ..value = 0;
  }

  void _start(TurnAnimation turn, BoardView before) {
    _turn = turn;
    _before = before;
    _cues = [...turn.cues]..sort((a, b) => a.at.compareTo(b.at));
    _nextPoints = turn.pointsAt;
    _ended = false;
    final length = AnimatedBoardPainter.lengthOf(turn);
    // Even a turn with nothing to show ends in a frame, never while building.
    _clock.duration = length > Duration.zero
        ? length
        : const Duration(milliseconds: 1);
    _time = _timeUntil(_clock.duration!);
    unawaited(_clock.forward());
  }

  Animation<Duration> _timeUntil(Duration end) =>
      _clock.drive(Tween(begin: Duration.zero, end: end));

  void _onTime() {
    final now = _time.value;
    while (_cues.isNotEmpty && _cues.first.at <= now) {
      widget.onCue(_cues.removeAt(0));
    }
    if (_nextPoints case Present(value: final spot) when spot.at <= now) {
      _nextPoints = const Optional.empty();
      _showPoints(spot);
    }
    if (!_ended && now >= _turn.length) {
      _ended = true;
      widget.onEnd();
    }
  }

  void _showPoints(PointsSpot spot) {
    if (widget.points > 0) {
      setState(() => _points = Optional.of(_ShownPoints(widget.points, spot)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final layout = HexBoardPainter.layoutFor(widget.board, widget.size);
    final lessMotion = MediaQuery.disableAnimationsOf(context);
    final CustomPainter painter = switch (widget.ending) {
      _ when _clock.isAnimating => AnimatedBoardPainter(
        before: _before,
        after: widget.board,
        turn: _turn,
        time: _time,
        theme: tokens,
        layout: layout,
        lessMotion: lessMotion,
      ),
      Present(value: final ending) => EndingBoardPainter(
        board: widget.board,
        ending: ending,
        theme: tokens,
        layout: layout,
        lessMotion: lessMotion,
      ),
      Empty() => HexBoardPainter(
        board: widget.board,
        theme: tokens,
        poses: widget.nudge == Offset.zero
            ? const {}
            : {
                for (final cell in HexBoardPainter.filledCellsOf(widget.board))
                  (cell.q, cell.r): CellPose(offset: widget.nudge),
              },
      ),
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // The animation draws many frames: only the board is drawn again.
        RepaintBoundary(
          child: CustomPaint(size: widget.size, painter: painter),
        ),
        if (_points case Present(value: final shown))
          FloatingPoints(
            key: ObjectKey(shown),
            points: shown.points,
            at: layout.centerOf(shown.spot.q, shown.spot.r),
            width: widget.size.width,
          ),
      ],
    );
  }
}

/// Points on the board. Each one is a different object, so the same points
/// in the same place float again.
class _ShownPoints {
  const _ShownPoints(this.points, this.spot);

  final int points;
  final PointsSpot spot;
}
