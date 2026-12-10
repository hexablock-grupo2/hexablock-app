import 'package:hexa_variants/hexa_variants.dart';

/// The pieces the Hexa Fit tray offers: those not on the figure, in the
/// order of the level.
///
/// The panel draws them and the gesture mapper reads the index of a gesture
/// in them, so both use this one function and always agree.
List<FitPiece> fitTray(FitState state) => List.unmodifiable([
  for (final piece in state.pieces)
    if (!state.isPlaced(piece.id)) piece,
]);
