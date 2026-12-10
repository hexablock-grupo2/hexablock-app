import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/marker_cell.dart';

void main() {
  const serializer = BoardSerializer<Marker>(
    cellToJson: _write,
    readCell: _read,
  );

  HexBoard<Marker> boardWith(Map<HexCoord, Marker> markers) {
    var board = HexBoard<Marker>.empty(HexagonShape(1));
    markers.forEach((coord, marker) => board = board.put(coord, marker));
    return board;
  }

  group('BoardSerializer', () {
    test('should_keep_every_cell_when_board_is_round_tripped', () {
      // Arrange
      final board = boardWith({
        const HexCoord(0, 0): const Marker('a'),
        const HexCoord(1, -1): const Marker('b'),
      });

      // Act
      final text = jsonEncode(serializer.toJson(board));
      final restored = serializer.read(jsonDecode(text) as List<dynamic>);

      // Assert
      final read = switch (restored) {
        Present(:final value) => value,
        Empty() => throw StateError('Expected a board.'),
      };
      expect(read.cellAt(const HexCoord(0, 0)), const Optional.of(Marker('a')));
      expect(
        read.cellAt(const HexCoord(1, -1)),
        const Optional.of(Marker('b')),
      );
      expect(read.cellAt(const HexCoord(0, 1)), const Optional<Marker>.empty());
    });

    test('should_keep_the_shape_when_cells_are_empty', () {
      // Arrange
      final board = boardWith({});

      // Act
      final json = serializer.toJson(board);
      final restored = serializer.read(json);

      // Assert
      expect(json, hasLength(7));
      final read = switch (restored) {
        Present(:final value) => value,
        Empty() => throw StateError('Expected a board.'),
      };
      expect(read.isEmptyAt(const HexCoord(1, 0)), isTrue);
      expect(read.isEmptyAt(const HexCoord(2, 0)), isFalse);
    });

    test('should_answer_empty_when_the_board_has_no_cells', () {
      // Arrange
      const json = <dynamic>[];

      // Act
      final restored = serializer.read(json);

      // Assert
      expect(restored, const Optional<HexBoard<Marker>>.empty());
    });

    test('should_answer_empty_when_a_cell_has_no_coordinates', () {
      // Arrange
      final json = <dynamic>[
        {'q': 0, 'r': 0},
        {'holds': 'a'},
      ];

      // Act
      final restored = serializer.read(json);

      // Assert
      expect(restored.isPresent, isFalse);
    });

    test('should_answer_empty_when_a_coordinate_is_not_a_number', () {
      // Arrange
      final json = <dynamic>[
        {'q': 'zero', 'r': 0},
      ];

      // Act
      final restored = serializer.read(json);

      // Assert
      expect(restored.isPresent, isFalse);
    });

    test('should_answer_empty_when_a_cell_content_cannot_be_read', () {
      // Arrange
      final json = <dynamic>[
        {'q': 0, 'r': 0, 'holds': 42},
      ];

      // Act
      final restored = serializer.read(json);

      // Assert
      expect(restored.isPresent, isFalse);
    });

    test('should_answer_empty_when_an_item_is_not_an_object', () {
      // Arrange
      final json = <dynamic>['not a cell'];

      // Act
      final restored = serializer.read(json);

      // Assert
      expect(restored.isPresent, isFalse);
    });
  });
}

Object _write(Marker marker) => marker.label;

Optional<Marker> _read(dynamic json) => switch (json) {
  final String label => Optional.of(Marker(label)),
  _ => const Optional.empty(),
};
