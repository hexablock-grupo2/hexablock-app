import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import 'level_dto.dart';

/// Reads and writes a [LevelDto] as the JSON of the level files and of the
/// server.
extension LevelDtoJson on LevelDto {
  /// The level written in [json]. It fails with [AdapterErrors.invalidLevel]
  /// when a field is missing or has the wrong type, or the order is below 1. It does not look inside
  /// `section`: only the reader of the level's game can.
  @useResult
  static Result<LevelDto, AppError> fromJson(JsonMap json) {
    if (json
        case {
          'id': final String id,
          'gameId': final String gameId,
          'order': final int order,
          'schemaVersion': final int schemaVersion,
          'section': final JsonMap section,
        }
        when id.isNotEmpty && gameId.isNotEmpty && order >= 1) {
      return Success(
        LevelDto(
          id: id,
          gameId: gameId,
          order: order,
          schemaVersion: schemaVersion,
          section: section,
        ),
      );
    }
    return Failure(
      AdapterErrors.invalidLevel(
        'a level needs a text id and gameId, an order from 1, a whole '
        'schemaVersion, and a section object',
      ),
    );
  }

  /// The level as the JSON that [fromJson] reads.
  JsonMap toJson() => {
    'id': id,
    'gameId': gameId,
    'order': order,
    'schemaVersion': schemaVersion,
    'section': section,
  };
}
