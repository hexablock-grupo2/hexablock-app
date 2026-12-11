import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../rendering/confetti_painter.dart';
import '../../theme/hexa_theme.dart';

/// What happens between the last move and the result: the animation of that
/// move ends, the win or lose moment is shown, and then the result opens,
/// once. The result was saved before any of this starts.
class EndMoment {
  EndMoment({
    required TickerProvider vsync,
    required this._onStart,
    required this._onOver,
  }) : _clock = AnimationController(
         vsync: vsync,
         duration: _length,
         animationBehavior: AnimationBehavior.preserve,
       ) {
    _clock.addStatusListener((status) {
      if (status.isCompleted) {
        _close();
      }
    });
  }

  static const Duration _length = Duration(milliseconds: 1500);

  static const String winSound = 'win';
  static const String loseSound = 'lose';

  final AnimationController _clock;

  /// Called when the moment starts, and when the result should open.
  final VoidCallback _onStart;
  final VoidCallback _onOver;

  _Stage _stage = _Stage.playing;
  bool _hidden = false;

  /// How long ago the moment started.
  late final Animation<Duration> time = _clock.drive(
    Tween(begin: Duration.zero, end: _length),
  );

  bool get isShowing => _stage == _Stage.moment;

  /// The game goes on, or a new one started.
  void reset() {
    if (_stage != _Stage.playing) {
      _stage = _Stage.playing;
      _clock.value = 0;
    }
  }

  /// The game ended. [turnShows] says whether its last turn has an animation:
  /// then the moment waits for [turnShown].
  void gameEnded({required bool turnShows}) {
    if (_stage == _Stage.playing) {
      _stage = _Stage.lastTurn;
      if (!turnShows) {
        turnShown();
      }
    }
  }

  /// The animation of a turn ended. Only the last one matters.
  void turnShown() {
    if (_stage == _Stage.lastTurn) {
      _stage = _Stage.ready;
      _startIfSeen();
    }
  }

  /// The player left the app: the moment waits until the player is back.
  void appHidden() => _hidden = true;

  void appResumed() {
    _hidden = false;
    _startIfSeen();
  }

  void _startIfSeen() {
    if (_stage == _Stage.ready && !_hidden) {
      _stage = _Stage.moment;
      unawaited(_clock.forward(from: 0));
      _onStart();
    }
  }

  /// Opens the result now, without the rest of the moment.
  void skip() {
    if (isShowing) {
      _clock.stop();
      _close();
    }
  }

  /// The screen opened on a game that had already ended: there is nothing to
  /// show.
  void openedFinished() {
    _stage = _Stage.over;
    _onOver();
  }

  void _close() {
    _stage = _Stage.over;
    _onOver();
  }

  void dispose() => _clock.dispose();
}

enum _Stage { playing, lastTurn, ready, moment, over }

/// Covers the game during its [EndMoment]: a tap skips it. After a win,
/// confetti falls.
class EndMomentLayer extends StatelessWidget {
  const EndMomentLayer({super.key, required this.moment, required this.won});

  final EndMoment moment;
  final bool won;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final confetti = won && !MediaQuery.disableAnimationsOf(context);
    final colors = tokens.pieceColors.values.toList();
    return AnimatedBuilder(
      animation: moment.time,
      builder: (context, _) {
        if (!moment.isShowing) {
          return const SizedBox.shrink();
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: moment.skip,
          child: confetti
              ? CustomPaint(
                  painter: ConfettiPainter(
                    elapsed: moment.time.value,
                    colors: colors,
                  ),
                )
              : null,
        );
      },
    );
  }
}
