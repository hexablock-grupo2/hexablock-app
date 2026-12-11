import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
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
