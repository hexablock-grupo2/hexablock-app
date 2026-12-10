import 'package:meta/meta.dart';

import '../shared/json_map.dart';

/// One level as the server and the bundled files write it (DTO).
///
/// [section] holds the level's own data, which only its game's level reader
/// understands.
@immutable
final class LevelDto {
  const LevelDto({
    required this.id,
    required this.gameId,
    required this.order,
    required this.schemaVersion,
    required this.section,
  });

  final String id;
  final String gameId;

  /// Its place in play order, from 1.
  final int order;

  final int schemaVersion;
  final JsonMap section;
}
