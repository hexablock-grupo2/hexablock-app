import 'dart:async';
import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_theme.dart';

/// Decides when the idle hint is shown and for how long, and holds how far it
/// has got, for the board and the tray to draw.
///
/// The hint shows after a quiet time, again a while after it ends, and at most
/// [most] times until the player makes a move. Any touch hides it. While it
/// waits it asks for no frame: only a timer runs.
class IdleHintController extends ChangeNotifier {
  IdleHintController({
    required TickerProvider vsync,
    required this._hint,
    required this._canShow,
    required this._unannounced,
  }) : _clock = AnimationController(
         vsync: vsync,
         duration: showTime,
         // With the phone's "remove animations" a normal one runs 20 times
         // faster. The drawing is what stays still.
         animationBehavior: AnimationBehavior.preserve,
       ) {
    _clock
      ..addListener(notifyListeners)
      ..addStatusListener((status) {
        if (status.isCompleted) {
          _ended();
        }
      });
  }

  /// How long the player must do nothing before the hint shows.
  static const Duration quietTime = Duration(seconds: 5);

  /// How long a hint shows.
  static const Duration showTime = Duration(milliseconds: 2600);

  /// How long after a hint ends the next one comes.
  static const Duration againTime = Duration(seconds: 8);

  /// How long to wait to look again when the hint may not show now.
  static const Duration retryTime = Duration(seconds: 2);

  /// How many hints show until the player makes a move.
  static const int most = 3;

  /// Asks the view model for the hint, when it is time.
  final IdleHint Function() _hint;

  /// Whether nothing is going on that the hint would get in the way of.
  final bool Function() _canShow;

  /// Whether what blocks the hint will end without telling anyone, like an
  /// animation or a held piece.
  final bool Function() _unannounced;

  final AnimationController _clock;
  Timer? _timer;

  IdleHint _shown = IdleHint.none;
  int _count = 0;
  int _moves = 0;
  int _fingers = 0;

  /// A finger that was down when the screen closed still lets go afterwards.
  bool _closed = false;

  /// The hint being shown, or [IdleHint.none].
  IdleHint get shown => _shown;

  bool get isShowing => !_shown.isNone;

  /// How far the hint has got, from 0 to 1.
  double get progress => _clock.value;

  /// How much of the hint is seen: it fades in and out.
  double get opacity {
    const fadeIn = 0.14;
    const fadeOutFrom = 0.8;
    final t = progress;
    if (t < fadeIn) {
      return t / fadeIn;
    }
    return t > fadeOutFrom ? (1 - t) / (1 - fadeOutFrom) : 1;
  }

  /// The game changed. A new move starts the count again; any change hides the
  /// hint and waits for the quiet time anew.
  void gameChanged(int moves) {
    if (moves != _moves) {
      _moves = moves;
      _count = 0;
    }
    restart();
  }

  /// Something that kept the hint away is over: hides the hint and waits for
  /// the quiet time anew.
  void restart() {
    _stopShowing();
    _wait(quietTime);
  }

  /// A finger went down anywhere: the hint goes at once.
  void touchStarted() {
    _fingers++;
    _stopShowing();
    _timer?.cancel();
  }

  /// A finger went up. When the last one does, the quiet time starts.
  void touchEnded() {
    _fingers = math.max(0, _fingers - 1);
    if (_fingers == 0) {
      _wait(quietTime);
    }
  }

  void _wait(Duration time) {
    _timer?.cancel();
    if (_fingers == 0 && !_closed) {
      _timer = Timer(time, _show);
    }
  }

  void _show() {
    if (_count >= most) {
      return;
    }
    if (!_canShow()) {
      // Only what nobody announces is looked at again. A change of the game
      // or the return of the app calls [restart].
      if (_unannounced()) {
        _wait(retryTime);
      }
      return;
    }
    _count++;
    final hint = _hint();
    if (hint.isNone) {
      _ended();
      return;
    }
    _shown = hint;
    unawaited(_clock.forward(from: 0));
    notifyListeners();
  }

  void _ended() {
    _stopShowing();
    if (_count < most) {
      _wait(againTime);
    }
  }

  void _stopShowing() {
    if (_clock.isAnimating || isShowing) {
      _clock.stop();
      _shown = IdleHint.none;
      _clock.value = 0;
    }
  }

  @override
  void dispose() {
    _closed = true;
    _timer?.cancel();
    _clock.dispose();
    super.dispose();
  }
}

/// Gives the board and the tray the controller that tells them what to draw.
class IdleHintScope extends InheritedWidget {
  const IdleHintScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final IdleHintController controller;

  /// The controller of the game screen above, or null when there is none.
  static IdleHintController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<IdleHintScope>()?.controller;

  @override
  bool updateShouldNotify(IdleHintScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Watches every touch on [child] without taking part in it, and hides the hint
/// when one starts.
class IdleHintLayer extends StatelessWidget {
  const IdleHintLayer({
    super.key,
    required this.controller,
    required this.child,
  });

  final IdleHintController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => IdleHintScope(
    controller: controller,
    child: Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => controller.touchStarted(),
      onPointerUp: (_) => controller.touchEnded(),
      onPointerCancel: (_) => controller.touchEnded(),
      child: child,
    ),
  );
}

/// Makes the tray item [index] shake while the hint points at it, and glow
/// instead when the phone asks to remove animations.
class HintedTrayItem extends StatelessWidget {
  const HintedTrayItem({super.key, required this.index, required this.child});

  /// The turns of a shake, in degrees, spread evenly over [_shakeTime].
  static const List<double> _tilts = [
    0,
    -8,
    8,
    -6,
    6,
    0,
    0,
    0,
    -8,
    8,
    -6,
    6,
    0,
  ];
  static const double _grow = 1.06;
  static const Duration _shakeTime = Duration(milliseconds: 2000);

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final controller = IdleHintScope.maybeOf(context);
    if (controller == null) {
      return child;
    }
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final calm = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: controller,
      child: child,
      builder: (context, child) {
        if (!controller.isShowing ||
            controller.shown.wiggle != Optional.of(index)) {
          return child!;
        }
        if (calm) {
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(tokens.buttonRadius),
              boxShadow: [
                BoxShadow(
                  color: tokens.cues.hint.withValues(
                    alpha: tokens.cues.hint.a * controller.opacity,
                  ),
                  blurRadius: 8,
                ),
              ],
            ),
            child: child,
          );
        }
        final elapsed =
            controller.progress * IdleHintController.showTime.inMilliseconds;
        final share = elapsed / _shakeTime.inMilliseconds;
        return Transform.scale(
          scale: _between(_scales, share),
          child: Transform.rotate(
            angle: _between(_tilts, share) * math.pi / 180,
            child: child,
          ),
        );
      },
    );
  }

  /// The value [share] of the way through [keys], which are spread evenly. It
  /// is the last one when the shake is over.
  static double _between(List<double> keys, double share) {
    if (share >= 1) {
      return keys.last;
    }
    final at = share * (keys.length - 1);
    final i = at.floor();
    return keys[i] + (keys[i + 1] - keys[i]) * (at - i);
  }

  /// The item is a little bigger whenever it is tilted.
  static final List<double> _scales = [
    for (final tilt in _tilts) tilt == 0 ? 1 : _grow,
  ];
}

/// How much the buttons that turn the tray item [index] stand out, from 0 to
/// 1, while the hint points at them: once up and down, a little after the item
/// starts to shake. With the phone's "remove animations" they stay lit.
class TurnButtonsHint extends StatelessWidget {
  const TurnButtonsHint({
    super.key,
    required this.index,
    required this.builder,
  });

  static const Duration _delay = Duration(milliseconds: 300);
  static const Duration _length = Duration(milliseconds: 900);

  final int index;

  /// Builds the buttons, given how much they stand out.
  final Widget Function(BuildContext context, double pulse) builder;

  @override
  Widget build(BuildContext context) {
    final controller = IdleHintScope.maybeOf(context);
    if (controller == null) {
      return builder(context, 0);
    }
    final calm = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final hint = controller.shown;
        if (!controller.isShowing ||
            !hint.pulseTurns ||
            hint.wiggle != Optional.of(index)) {
          return builder(context, 0);
        }
        if (calm) {
          return builder(context, 1);
        }
        final elapsed =
            controller.progress * IdleHintController.showTime.inMilliseconds;
        final share =
            (elapsed - _delay.inMilliseconds) / _length.inMilliseconds;
        return builder(
          context,
          share <= 0 || share >= 1 ? 0 : 1 - (2 * share - 1).abs(),
        );
      },
    );
  }
}
