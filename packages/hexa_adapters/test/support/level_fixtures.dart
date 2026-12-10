import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';

/// The section of a small Hexa Fit level: a figure of 4 cells covered by a
/// piece of 3 cells and a piece of 1 cell.
JsonMap fitSection() => {
  'figure': [
    {'q': 0, 'r': 0},
    {'q': 1, 'r': 0},
    {'q': 2, 'r': 0},
    {'q': 0, 'r': 1},
  ],
  'pieces': [
    {
      'id': 1,
      'cells': [
        {'q': 0, 'r': 0},
        {'q': 1, 'r': 0},
        {'q': 0, 'r': 1},
      ],
    },
    {
      'id': 2,
      'cells': [
        {'q': 0, 'r': 0},
      ],
    },
  ],
  'thresholds': {'maxMoves': 4, 'maxTimeMs': 48000},
};

JsonMap sortSection() => {
  'radius': 2,
  'goals': 1,
  'colors': ['red', 'blue'],
};

LevelDto levelDto(
  String id, {
  String gameId = 'hexa-fit',
  int order = 1,
  int schemaVersion = 1,
  JsonMap? section,
}) => LevelDto(
  id: id,
  gameId: gameId,
  order: order,
  schemaVersion: schemaVersion,
  section: section ?? fitSection(),
);

/// The text of a level file for [dto].
String levelFile(LevelDto dto) => jsonEncode(dto.toJson());
