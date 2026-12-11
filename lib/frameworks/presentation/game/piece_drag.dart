import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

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

  /// Where a piece is drawn when the [finger] carries it: as big as on the
  /// board and centred over the finger.
  HexLayout placeOf(BoardView shape, Offset finger) => HexLayout.standing(
    [for (final cell in shape.cells) (cell.q, cell.r)],
    size: layout.size,
    on: finger - Offset(0, liftAt(finger.dy)),
  );
}

/// The tray item in the hand of the player.
@immutable
class CarriedPiece {
  const CarriedPiece({
    required this.index,
    required this.shape,
    required this.place,
    required this.landing,
  });

  /// Its place in the tray.
  final int index;

  final BoardView shape;

  /// Where it is drawn on the screen.
  final HexLayout place;

  final Landing landing;
}

/// The tray item that the player carries over the board, from the finger going
/// down on it until the item lands or goes back. Only one finger carries.
class PieceDrag extends ChangeNotifier {
  PieceDrag({required this._board, required this._onLift});

  /// Finds the board, which moves when the phone turns.
  final Optional<BoardSpot> Function() _board;

  /// Called when the player picks an item up.
  final VoidCallback _onLift;

  /// The finger that went down on a tray item, and where it is.
  Optional<int> _pointer = const Optional.empty();
  Offset _finger = Offset.zero;
  int _index = 0;

  /// Whether the finger moved enough to carry the item away.
  bool _moving = false;

  /// Whether the item was let go and the game has not answered.
  bool _waiting = false;

  Optional<CarriedPiece> _piece = const Optional.empty();

  /// The item being carried, if any.
  Optional<CarriedPiece> get piece => _piece;

  /// Whether the player carries the tray item [index].
  bool carries(int index) => switch (_piece) {
    Present(value: final piece) => piece.index == index,
    Empty() => false,
  };

  /// A finger went down on the tray item [index].
  void touch(int index, {required int pointer, required Offset at}) {
    if (!_pointer.isPresent && !_piece.isPresent) {
      _pointer = Optional.of(pointer);
      _finger = at;
      _index = index;
    }
  }

  /// Picks up the tray item [index], of this [shape], if it was touched first.
  void lift(int index, BoardView shape) {
    if (_pointer.isPresent && _index == index && !_piece.isPresent) {
      _hold(shape);
      if (_piece.isPresent) {
        _onLift();
      }
    }
  }

  /// The tray item [index] leaves the tray.
  void startMoving(int index, BoardView shape) {
    lift(index, shape);
    _moving = _moving || carries(index);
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
    if (_piece case Present(value: final piece) when !_waiting) {
      _hold(piece.shape);
    }
  }

  /// The item was let go: it stays where it is until the game answers.
  void wait() => _waiting = true;

  /// The game answered.
  void answered() {
    if (_waiting) {
      clear();
    }
  }

  /// The drag of the tray item [index] ended without a drop.
  void cancel(int index) {
    if (carries(index) && !_waiting) {
      clear();
    }
  }

  void clear() {
    _pointer = const Optional.empty();
    _moving = false;
    _waiting = false;
    if (_piece.isPresent) {
      _piece = const Optional.empty();
      notifyListeners();
    }
  }

  void _hold(BoardView shape) {
    if (_board() case Present(value: final spot)) {
      final place = spot.placeOf(shape, _finger);
      _piece = Optional.of(
        CarriedPiece(
          index: _index,
          shape: shape,
          place: place,
          landing: Landing.at(
            place.origin,
            index: _index,
            shape: shape,
            board: spot.board,
            layout: spot.layout,
            allowed: spot.allowed,
          ),
        ),
      );
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _pointer = const Optional.empty();
    _piece = const Optional.empty();
    super.dispose();
  }
}
