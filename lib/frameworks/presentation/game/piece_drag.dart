import 'dart:async';
import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../rendering/hex_board_painter.dart';
import '../../rendering/hex_layout.dart';
import 'landing.dart';

/// How far above the finger a carried piece is drawn, in logical pixels, so
/// the finger does not cover it.
const double pickupLift = 70;

/// The board on the screen, where a carried piece can land.
@immutable
class BoardSpot {
  const BoardSpot({
    required this.board,
    required this.layout,
    required this.allowed,
    required this.screenHeight,
  });

  /// The least room between the finger and the bottom of the screen.
  static const double _margin = 16;

  /// How much lower than the finger a piece may be.
  static const double _mostBelow = 40;

  /// How far above the lowest place of the finger the piece starts to come
  /// closer to it.
  static const double _comesDown = 200;

  final BoardView board;

  /// Where the cells are on the screen.
  final HexLayout layout;

  /// What the game would say to each gesture.
  final AllowedGestures allowed;

  final double screenHeight;

  /// How far above a [finger] at this height a piece is drawn. It is less near
  /// the bottom of a screen with no room under the board, so that the piece
  /// can reach the last row.
  double liftAt(double finger) {
    final bottom = board.cells.fold(
      0.0,
      (low, cell) =>
          math.max(low, layout.centerOf(cell.q, cell.r).dy + layout.size),
    );
    final lowest = math.min(screenHeight - _margin, bottom + pickupLift);
    final least = math.max(-_mostBelow, lowest - bottom);
    final share = ((finger - (lowest - _comesDown)) / _comesDown).clamp(0, 1);
    return pickupLift - math.max(0, pickupLift - least) * share;
  }
}

/// The tray item in the hand of the player.
@immutable
class CarriedPiece {
  /// The tray item [index], of this [shape], carried by a [finger] over a
  /// board: as big as on it, and centred over the finger.
  factory CarriedPiece({
    required int index,
    required BoardView shape,
    required Offset finger,
    required BoardSpot spot,
  }) {
    final foot = finger - Offset(0, spot.liftAt(finger.dy));
    final place = HexLayout.standing(
      [for (final cell in shape.cells) (cell.q, cell.r)],
      size: spot.layout.size,
      on: foot,
    );
    final landing = Landing.at(
      place.origin,
      index: index,
      shape: shape,
      board: spot.board,
      layout: spot.layout,
      allowed: spot.allowed,
    );
    return CarriedPiece._(index, shape, foot, place, landing);
  }

  const CarriedPiece._(
    this.index,
    this.shape,
    this._foot,
    this.place,
    this.landing,
  );

  /// Its place in the tray.
  final int index;

  final BoardView shape;

  /// The middle of its bottom edge.
  final Offset _foot;

  /// Where it is on the screen.
  final HexLayout place;

  final Landing landing;

  /// Its place when it is [scale] times as big.
  HexLayout placeAt(double scale) => HexLayout(
    size: place.size * scale,
    origin: _foot + (place.origin - _foot) * scale,
  );
}

/// The tray item that the player carries over the board, from the finger going
/// down on it until the item lands or is back in the tray. Only one finger
/// carries.
class PieceDrag extends ChangeNotifier {
  PieceDrag({
    required TickerProvider vsync,
    required this._board,
    required this._onLift,
    required this._lessMotion,
  }) : _clock = AnimationController(
         vsync: vsync,
         animationBehavior: AnimationBehavior.preserve,
       ) {
    _clock
      ..addListener(notifyListeners)
      ..addStatusListener((status) {
        if (status.isCompleted) {
          _endAnimation();
        }
      });
  }

  static const Duration _popTime = Duration(milliseconds: 130);
  static const Duration _returnTime = Duration(milliseconds: 430);

  /// The size of an item that pops up.
  static final Animatable<double> _popScale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.5, end: 1.07), weight: 75),
    TweenSequenceItem(tween: Tween(begin: 1.07, end: 1.0), weight: 25),
  ]).chain(CurveTween(curve: Curves.easeOut));

  /// A refused item shakes first, and then goes to the tray.
  static const double _shakeShare = 0.425;
  static const List<double> _shakes = [0, -9, 9, -7, 5, 0];

  static final Animatable<double> _shakeX = TweenSequence([
    for (var i = 1; i < _shakes.length; i++)
      TweenSequenceItem(
        tween: Tween(begin: _shakes[i - 1], end: _shakes[i]),
        weight: _shakeShare / (_shakes.length - 1),
      ),
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 1 - _shakeShare),
  ]).chain(CurveTween(curve: Curves.easeInOut));

  static final Animatable<double> _wayBack = CurveTween(
    curve: const Interval(_shakeShare, 1),
  ).chain(CurveTween(curve: Curves.easeInOut));

  /// Finds the board, which moves when the phone turns.
  final Optional<BoardSpot> Function() _board;

  /// Called when the player picks an item up.
  final VoidCallback _onLift;

  /// Whether the player asked the phone to remove animations.
  final bool Function() _lessMotion;

  final AnimationController _clock;

  /// The finger that went down on a tray item, and where it is.
  Optional<int> _pointer = const Optional.empty();
  Offset _finger = Offset.zero;

  /// The tray item it went down on, and the room of that item on the screen.
  int _index = 0;
  Rect _slot = Rect.zero;

  /// Whether the finger moved enough to carry the item away.
  bool _moving = false;

  Optional<CarriedPiece> _piece = const Optional.empty();
  _Stage _stage = _Stage.held;

  /// The tray item that shakes without having been carried.
  Optional<int> _shaking = const Optional.empty();

  /// The item being carried, if any.
  Optional<CarriedPiece> get piece => _piece;

  /// Whether the player carries the tray item [index], or it is on its way
  /// back.
  bool carries(int index) => switch (_piece) {
    Present(value: final piece) => piece.index == index,
    Empty() => false,
  };

  /// Whether the tray item [index] is in the hand of the player.
  bool holds(int index) => carries(index) && _stage == _Stage.held;

  /// Whether the cells under the carried item are outlined.
  bool get showsLanding => switch (_piece) {
    Present(value: final piece) =>
      _stage != _Stage.goingBack && piece.landing.isShown,
    Empty() => false,
  };

  /// Where [piece] is drawn now.
  HexLayout drawnPlaceOf(CarriedPiece piece) {
    if (!_clock.isAnimating) {
      return piece.place;
    }
    final now = _clock.value;
    if (_stage != _Stage.goingBack) {
      return piece.placeAt(_popScale.transform(now));
    }
    final home = HexBoardPainter.layoutFor(piece.shape, _slot.size);
    final way = _wayBack.transform(now);
    final from = piece.place;
    return HexLayout(
      size: from.size + (home.size - from.size) * way,
      origin:
          Offset.lerp(from.origin, _slot.topLeft + home.origin, way)! +
          Offset(_shakeX.transform(now), 0),
    );
  }

  /// How far the tray item [index] is from its place because it shakes.
  double shakeOf(int index) =>
      _shaking == Optional.of(index) ? _shakeX.transform(_clock.value) : 0;

  /// A finger went down on the tray item [index], drawn in [slot].
  void touch(
    int index, {
    required int pointer,
    required Offset at,
    required Rect slot,
  }) {
    if (_stage == _Stage.goingBack) {
      clear();
    }
    if (!_pointer.isPresent && !_piece.isPresent) {
      _pointer = Optional.of(pointer);
      _finger = at;
      _index = index;
      _slot = slot;
    }
  }

  /// Picks up the tray item [index], of this [shape], if it was touched first.
  void lift(int index, BoardView shape) {
    if (_pointer.isPresent && _index == index && !_piece.isPresent) {
      _hold(shape);
      if (_piece.isPresent) {
        _shaking = const Optional.empty();
        _onLift();
        _animate(_popTime);
      }
    }
  }

  /// The tray item [index] leaves the tray.
  void startMoving(int index, BoardView shape) {
    lift(index, shape);
    _moving = _moving || holds(index);
  }

  void moveFinger(int pointer, Offset to) {
    if (_pointer == Optional.of(pointer)) {
      _finger = to;
      refresh();
    }
  }

  /// The finger went up. An item that did not leave the tray was only tapped.
  void letGo(int pointer) {
    if (_pointer == Optional.of(pointer) && !_moving) {
      clear();
    }
  }

  /// Looks again at where the item would land.
  void refresh() {
    if (_piece case Present(value: final piece) when _stage == _Stage.held) {
      _hold(piece.shape);
    }
  }

  /// The item was let go: it stays where it is until the game answers.
  void wait() => _stage = _Stage.waiting;

  /// The game answered.
  void answered() {
    if (_stage == _Stage.waiting) {
      clear();
    }
  }

  /// The item cannot land: it shakes and goes back to the tray.
  void goBack() {
    if (!_piece.isPresent) {
      return;
    }
    if (_lessMotion()) {
      clear();
    } else {
      _freeFinger();
      _stage = _Stage.goingBack;
      _animate(_returnTime);
    }
  }

  /// The tray item [index], which is in the tray, cannot land.
  void shake(int index) {
    if (!_piece.isPresent && !_lessMotion()) {
      _shaking = Optional.of(index);
      _animate(_returnTime);
    }
  }

  /// The drag of the tray item [index] ended without a drop.
  void cancel(int index) {
    if (holds(index)) {
      clear();
    }
  }

  void clear() {
    _freeFinger();
    _stage = _Stage.held;
    if (_piece.isPresent) {
      _piece = const Optional.empty();
      _clock.stop();
      notifyListeners();
    }
  }

  void _freeFinger() {
    _pointer = const Optional.empty();
    _moving = false;
  }

  void _hold(BoardView shape) {
    if (_board() case Present(value: final spot)) {
      _piece = Optional.of(
        CarriedPiece(index: _index, shape: shape, finger: _finger, spot: spot),
      );
      notifyListeners();
    }
  }

  void _animate(Duration time) {
    if (!_lessMotion()) {
      _clock.duration = time;
      unawaited(_clock.forward(from: 0));
    }
  }

  void _endAnimation() {
    _shaking = const Optional.empty();
    if (_stage == _Stage.goingBack) {
      clear();
    }
  }

  @override
  void dispose() {
    _freeFinger();
    _stage = _Stage.held;
    _piece = const Optional.empty();
    _clock.dispose();
    super.dispose();
  }
}

enum _Stage { held, waiting, goingBack }
