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

/// Saves and restores the state of Hexa Sort: the board, where each cell is
/// a stack (its colours, from the bottom up), the next stack and the goals.
final class SortStateSerializer implements IStateSerializer<SortState> {
  const SortStateSerializer();

  static const BoardSerializer<ColorStack> _boards = BoardSerializer(
    cellToJson: _stackToJson,
    readCell: _readStack,
  );

  @override
  JsonMap toJson(SortState state) => {
    'board': _boards.toJson(state.board()),
    'next': _stackToJson(state.next),
    'goalsDone': state.goalsDone,
    'goalsTarget': state.goalsTarget,
  };

  @override
  @useResult
  Result<SortState, AppError> fromJson(JsonMap json) {
    if (json case {
      'board': final List<dynamic> cells,
      'next': final List<dynamic> chips,
      'goalsDone': final int goalsDone,
      'goalsTarget': final int goalsTarget,
    }) {
      if ((_boards.read(cells), _readStack(chips)) case (
        Present(value: final board),
        Present(value: final next),
      )) {
        return Success(
          SortState(
            board,
            next: next,
            goalsDone: goalsDone,
            goalsTarget: goalsTarget,
          ),
        );
      }
    }
    return const Failure(AdapterErrors.unreadableData);
  }

  /// The colours of [stack], from the bottom up: a stack only shows its top,
  /// so the chips are taken off one by one.
  static Object _stackToJson(ColorStack stack) {
    final fromTheTop = <String>[];
    for (
      var rest = Optional.of(stack);
      rest is Present<ColorStack>;
      rest = rest.value.withoutTop(1)
    ) {
      fromTheTop.add(rest.value.topColor().name);
    }
    return fromTheTop.reversed.toList();
  }

  /// A stack has at least one chip.
  static Optional<ColorStack> _readStack(dynamic json) {
    if (json case [_, ...]) {
      if (readEach(json, readColor) case Present(value: final chips)) {
        return Optional.of(ColorStack(chips));
      }
    }
    return const Optional.empty();
  }
}
