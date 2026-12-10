import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/level_fixtures.dart';

void main() {
  const reader = FitLevelReader();

  Matcher invalidLevel() => isA<Failure<FitLevel, InvalidLevel>>();

  FitLevel levelOf(Result<FitLevel, InvalidLevel> result) => switch (result) {
    Success(:final value) => value,
    Failure(:final error) => throw StateError('Expected a level: $error'),
  };

  List<dynamic> listIn(JsonMap section, String key) =>
      section[key] as List<dynamic>;

  group('FitLevelReader', () {
    test('should_build_fit_level_when_hexa_fit_01_json', () {
      // Arrange
      final dto = levelDto('hexa-fit-01');

      // Act
      final level = levelOf(reader.read(dto));

      // Assert
      expect(level.id, const LevelId('hexa-fit-01'));
      expect(level.figure.cells, {
        const HexCoord(0, 0),
        const HexCoord(1, 0),
        const HexCoord(2, 0),
        const HexCoord(0, 1),
      });
      expect(level.pieces.map((piece) => piece.id), [
        const PieceId(1),
        const PieceId(2),
      ]);
      expect(level.pieces.map((piece) => piece.area()), [3, 1]);
      expect(
        level.thresholds,
        const StarThresholds(maxMoves: 4, maxTime: Duration(seconds: 48)),
      );
    });

    test('should_build_fit_level_when_a_figure_cell_is_given_twice', () {
      // Arrange
      final section = fitSection();
      listIn(section, 'figure').add({'q': 0, 'r': 0});

      // Act
      final level = levelOf(
        reader.read(levelDto('hexa-fit-01', section: section)),
      );

      // Assert
      expect(level.figure.cells, hasLength(4));
    });

    test('should_fail_invalid_level_when_pieces_area_differs', () {
      // Arrange
      final section = fitSection();
      listIn(section, 'pieces').removeLast();

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_a_piece_cell_is_given_twice', () {
      // Arrange
      final section = fitSection();
      final first = listIn(section, 'pieces').first as JsonMap;
      listIn(first, 'cells').add({'q': 0, 'r': 0});
      listIn(first, 'cells').removeAt(1);

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_thresholds_are_missing', () {
      // Arrange
      final section = fitSection()..remove('thresholds');

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_thresholds_are_not_numbers', () {
      // Arrange
      final section = fitSection()
        ..['thresholds'] = {'maxMoves': '4', 'maxTimeMs': 48000};

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_a_limit_is_zero', () {
      // Arrange
      final section = fitSection()
        ..['thresholds'] = {'maxMoves': 0, 'maxTimeMs': 48000};

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_the_figure_is_missing', () {
      // Arrange
      final section = fitSection()..remove('figure');

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_a_cell_has_no_r', () {
      // Arrange
      final section = fitSection();
      listIn(section, 'figure').add({'q': 5});

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_a_piece_has_no_cells', () {
      // Arrange
      final section = fitSection();
      listIn(section, 'pieces').add({'id': 3, 'cells': <dynamic>[]});

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_a_piece_has_no_id', () {
      // Arrange
      final section = fitSection();
      listIn(section, 'pieces').add({
        'cells': [
          {'q': 0, 'r': 0},
        ],
      });

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_two_pieces_share_an_id', () {
      // Arrange
      final section = fitSection();
      final second = listIn(section, 'pieces')[1] as JsonMap;
      second['id'] = 1;

      // Act
      final result = reader.read(levelDto('hexa-fit-01', section: section));

      // Assert
      expect(result, invalidLevel());
    });

    test('should_fail_invalid_level_when_the_schema_is_not_supported', () {
      // Arrange
      final dto = levelDto('hexa-fit-01', schemaVersion: 2);

      // Act
      final result = reader.read(dto);

      // Assert
      expect(result, invalidLevel());
    });
  });
}
