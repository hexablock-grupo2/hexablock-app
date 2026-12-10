import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

/// The first slide that changes the board, trying the directions in order.
Slide firstLegalSlide(MergeState state) {
  for (final direction in HexDirection.values) {
    if (const MergeSlider<NumberTile>()
        .slide(state.board(), direction)
        .changed) {
      return Slide(direction);
    }
  }
  return fail('No slide changes the board');
}

/// The first tray piece that fits, on the first cell where it does.
PlacePiece firstLegalPlacement(LinesState state) {
  final board = state.board();
  for (var index = 0; index < state.tray.length; index++) {
    final shape = state.tray[index].shape;
    final cells = board.cells();
    for (
      var next = cells.next();
      next is Present<HexCoord>;
      next = cells.next()
    ) {
      if (shape.placedAt(next.value).every(board.isEmptyAt)) {
        return PlacePiece(index, next.value);
      }
    }
  }
  return fail('No tray piece fits');
}

/// The first empty cell, in the board's order.
PlaceStack firstFreeCell(SortState state) {
  final board = state.board();
  final cells = board.cells();
  for (
    var next = cells.next();
    next is Present<HexCoord>;
    next = cells.next()
  ) {
    if (board.isEmptyAt(next.value)) {
      return PlaceStack(next.value);
    }
  }
  return fail('The board is full');
}

/// Places the first piece that is still off the figure, on the first cell
/// where it fits.
FitMove nextFitPlacement(FitState state) {
  final board = state.board();
  for (final piece in state.pieces) {
    if (state.isPlaced(piece.id)) {
      continue;
    }
    final cells = board.cells();
    for (
      var next = cells.next();
      next is Present<HexCoord>;
      next = cells.next()
    ) {
      if (piece.shape.placedAt(next.value).every(board.isEmptyAt)) {
        return PlaceFitPiece(piece.id, next.value);
      }
    }
  }
  return fail('No piece can be placed');
}
