import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:meta/meta.dart';

import '../dtos/level_dto.dart';
import '../shared/json_support.dart';
import 'level_reader.dart';

/// Reads a Hexa Sort level: the section holds `radius`, `goals` and `colors`
/// (the names of [TileColor]). [SortLevelBuilder] checks the values.
final class SortLevelReader implements ILevelReader<SortLevel> {
  const SortLevelReader();

  @override
  @useResult
  Result<SortLevel, InvalidLevel> read(LevelDto dto) {
    if (dto.schemaVersion != supportedLevelSchema) {
      return Failure(
        InvalidLevel(
          '${dto.id}: schema version ${dto.schemaVersion} is not supported',
        ),
      );
    }
    if (dto.section case {
      'radius': final int radius,
      'goals': final int goals,
      'colors': final List<dynamic> names,
    }) {
      if (readEach(names, _readColor) case Present(value: final colors)) {
        return (SortLevelBuilder(LevelId(dto.id))
              ..withRadius(radius)
              ..withGoals(goals)
              ..withColors(colors))
            .build();
      }
      return Failure(InvalidLevel('${dto.id}: unknown colour in colors'));
    }
    return Failure(
      InvalidLevel(
        '${dto.id}: the section needs radius, goals and a list of colors',
      ),
    );
  }

  static Optional<TileColor> _readColor(dynamic name) => switch (name) {
    final String text => switch (TileColor.values.asNameMap()[text]) {
      final TileColor color => Optional.of(color),
      null => const Optional<TileColor>.empty(),
    },
    _ => const Optional<TileColor>.empty(),
  };
}
