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

/// Saves and restores the state of Hexa Fit: the board, where each cell is
/// the id of the piece that covers it, and the pieces, turned as the player
/// left them.
final class FitStateSerializer implements IStateSerializer<FitState> {
  const FitStateSerializer();

  static const BoardSerializer<PieceId> _boards = BoardSerializer(
    cellToJson: _idToJson,
    readCell: _readId,
  );

  @override
  JsonMap toJson(FitState state) => {
    'board': _boards.toJson(state.board()),
    'pieces': [
      for (final piece in state.pieces)
        {'id': piece.id.value, 'cells': pieceToJson(piece.shape)},
    ],
  };

  @override
  @useResult
  Result<FitState, AppError> fromJson(JsonMap json) {
    if (json case {
      'board': final List<dynamic> cells,
      'pieces': final List<dynamic> saved,
    }) {
      if ((_boards.read(cells), readEach(saved, _readPiece)) case (
        Present(value: final board),
        Present(value: final pieces),
      )) {
        return Success(FitState(board, pieces: pieces));
      }
    }
    return const Failure(AdapterErrors.unreadableData);
  }

  static Object _idToJson(PieceId id) => id.value;

  static Optional<PieceId> _readId(dynamic json) => switch (json) {
    final int value => Optional.of(PieceId(value)),
    _ => const Optional.empty(),
  };

  static Optional<FitPiece> _readPiece(dynamic json) {
    if (json case {'id': final int id, 'cells': final List<dynamic> cells}) {
      if (readPiece(cells) case Present(value: final shape)) {
        return Optional.of(FitPiece(PieceId(id), shape));
      }
    }
    return const Optional.empty();
  }
}
