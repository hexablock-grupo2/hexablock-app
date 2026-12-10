import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:meta/meta.dart';

import '../dtos/level_dto.dart';

/// The version of the level section that the readers of this app understand.
const int supportedLevelSchema = 1;

/// Turns the section of a [LevelDto] into the level of one game (Strategy).
///
/// Each game with levels has its own reader, because only it knows what its
/// section holds. The generic code receives the reader and never asks which
/// game it is for.
///
/// It never throws: data that is not a valid level is an [InvalidLevel].
///
/// Bounded generic: `TLevel extends Object`, like the other type parameters
/// of the engine, so a level is never null.
abstract interface class ILevelReader<TLevel extends Object> {
  /// The level written in [dto], or why it is not valid.
  @useResult
  Result<TLevel, InvalidLevel> read(LevelDto dto);
}

/// Fails when [dto] is written in a schema version that the readers do not
/// understand. Every reader starts with it.
@useResult
Result<void, InvalidLevel> checkSchemaVersion(LevelDto dto) =>
    dto.schemaVersion == supportedLevelSchema
    ? const Success(null)
    : Failure(
        InvalidLevel(
          '${dto.id}: schema version ${dto.schemaVersion} is not supported',
        ),
      );
