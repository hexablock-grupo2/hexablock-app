import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import '../shared/json_support.dart';
import 'board_serializer.dart';
import 'piece_json.dart';
import 'state_serializer.dart';

/// Saves and restores the state of Hexa Lines: the board, where each cell is
/// its colour, the tray and the streak.
final class LinesStateSerializer implements IStateSerializer<LinesState> {
  const LinesStateSerializer();

  static const BoardSerializer<TileColor> _boards = BoardSerializer(
    cellToJson: _colorToJson,
    readCell: readColor,
  );

  @override
  JsonMap toJson(LinesState state) => {
    'board': _boards.toJson(state.board()),
    'tray': [
      for (final piece in state.tray)
        {'color': piece.color.name, 'cells': pieceToJson(piece.shape)},
    ],
    'streak': state.streak,
  };

  @override
  @useResult
  Result<LinesState, AppError> fromJson(JsonMap json) {
    if (json case {
      'board': final List<dynamic> cells,
      'tray': final List<dynamic> pieces,
      'streak': final int streak,
    }) {
      if ((_boards.read(cells), readEach(pieces, _readPiece)) case (
        Present(value: final board),
        Present(value: final tray),
      )) {
        return Success(LinesState(board, tray, streak: streak));
      }
    }
    return const Failure(AdapterErrors.unreadableData);
  }

  static Object _colorToJson(TileColor color) => color.name;

  static Optional<ColoredPiece> _readPiece(dynamic json) {
    if (json case {
      'color': final String name,
      'cells': final List<dynamic> cells,
    }) {
      if ((readColor(name), readPiece(cells)) case (
        Present(value: final color),
        Present(value: final shape),
      )) {
        return Optional.of(ColoredPiece(shape, color));
      }
    }
    return const Optional.empty();
  }
}
