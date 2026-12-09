import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import 'board_serializer.dart';
import 'state_serializer.dart';

/// Saves and restores the state of Hexa Merge: the board, where each tile is
/// its number.
final class MergeStateSerializer implements IStateSerializer<MergeState> {
  const MergeStateSerializer();

  static const BoardSerializer<NumberTile> _boards = BoardSerializer(
    cellToJson: _tileToJson,
    readCell: _readTile,
  );

  @override
  JsonMap toJson(MergeState state) => {'board': _boards.toJson(state.board())};

  @override
  @useResult
  Result<MergeState, AppError> fromJson(JsonMap json) {
    if (json case {'board': final List<dynamic> cells}) {
      if (_boards.read(cells) case Present(value: final board)) {
        return Success(MergeState(board));
      }
    }
    return const Failure(AdapterErrors.unreadableData);
  }

  static Object _tileToJson(NumberTile tile) => tile.value;

  /// Only powers of two from 2 up are tiles.
  static Optional<NumberTile> _readTile(dynamic json) => switch (json) {
    final int value when value >= 2 && value & (value - 1) == 0 => Optional.of(
      NumberTile(value),
    ),
    _ => const Optional.empty(),
  };
}
