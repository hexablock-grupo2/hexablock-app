import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import '../shared/json_support.dart';

/// A saved game as simple values, ready to become JSON (DTO): what
/// "continue game" needs. Only games in progress are saved, so it has no
/// outcome.
@immutable
final class SavedGameDto {
  const SavedGameDto({
    required this.gameId,
    required this.levelId,
    required this.seed,
    required this.score,
    required this.moves,
    required this.undos,
    required this.playedMillis,
    required this.state,
  });

  final String gameId;

  /// The level being played, or empty in an endless game.
  final Optional<String> levelId;

  /// The seed to go on with the same random numbers.
  final int seed;

  /// The points so far, or empty when the variant gives none.
  final Optional<int> score;

  final int moves;

  /// How many times the player undid, so continuing does not give the undos
  /// back.
  final int undos;

  /// The time played; 0 when the variant has no stopwatch.
  final int playedMillis;

  /// The state, written by the variant's `IStateSerializer`.
  final JsonMap state;

  /// The saved game written in [json]. It fails with
  /// [AdapterErrors.unreadableData] when it is not one.
  @useResult
  static Result<SavedGameDto, AppError> fromJson(JsonMap json) {
    if (json
        case {
          'gameId': final String gameId,
          'seed': final int seed,
          'moves': final int moves,
          'undos': final int undos,
          'playedMillis': final int playedMillis,
          'state': final JsonMap state,
        }
        when isMissingOr<String>(json, 'levelId') &&
            isMissingOr<int>(json, 'score')) {
      return Success(
        SavedGameDto(
          gameId: gameId,
          levelId: readOptionalField(json, 'levelId'),
          seed: seed,
          score: readOptionalField(json, 'score'),
          moves: moves,
          undos: undos,
          playedMillis: playedMillis,
          state: state,
        ),
      );
    }
    return const Failure(AdapterErrors.unreadableData);
  }

  JsonMap toJson() => {
    'gameId': gameId,
    if (levelId case Present(value: final level)) 'levelId': level,
    'seed': seed,
    if (score case Present(value: final points)) 'score': points,
    'moves': moves,
    'undos': undos,
    'playedMillis': playedMillis,
    'state': state,
  };
}
