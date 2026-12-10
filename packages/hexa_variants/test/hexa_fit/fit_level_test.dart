import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/fit_fixture.dart';

void main() {
  const id = LevelId('hexa-fit-1');
  const figure = [
    HexCoord(0, 0),
    HexCoord(1, 0),
    HexCoord(2, 0),
    HexCoord(0, 1),
    HexCoord(1, 1),
  ];
  final line3 = Piece(const [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0)]);
  final line2 = Piece(const [HexCoord(0, 0), HexCoord(1, 0)]);

  /// A valid level, the same as the fixture, ready to be changed.
  FitLevelBuilder validBuilder() =>
      FitLevelBuilder(id)
          .withFigure(figure)
          .addPiece(triple, line3)
          .addPiece(domino, line2)
          .withThresholds(docLimits);

  FitLevel levelFrom(FitLevelBuilder builder) => switch (builder.build()) {
    Success(:final value) => value,
    Failure(:final error) => fail('Invalid: ${error.message}'),
  };

  InvalidLevel invalidBecause(FitLevelBuilder builder) =>
      switch (builder.build()) {
        Failure(:final error) => error,
        Success() => fail('The level is valid, but it should not be'),
      };

  group('FitLevelBuilder', () {
    // APP-05 fit_level #01
    test('should_build_the_level_when_data_is_valid', () {
      // Arrange
      final builder = validBuilder();

      // Act
      final level = levelFrom(builder);

      // Assert
      expect(level.id, id);
      expect(level.figure.cells, figure.toSet());
      expect(level.pieces.map((piece) => piece.id), [triple, domino]);
      expect(level.pieces.map((piece) => piece.area()), [3, 2]);
      expect(level.thresholds, docLimits);
    });

    // APP-05 fit_level #02
    test('should_count_a_cell_once_when_the_figure_gives_it_twice', () {
      // Arrange
      final builder = validBuilder().withFigure([
        ...figure,
        const HexCoord(0, 0),
      ]);

      // Act
      final level = levelFrom(builder);

      // Assert
      expect(level.figure.cells, hasLength(5));
    });

    // APP-05 fit_level #03
    test('should_fail_with_invalid_level_when_figure_is_invalid', () {
      // Arrange
      final builder = validBuilder().withFigure(const []);

      // Act
      final reason = invalidBecause(builder);

      // Assert
      expect(reason, const InvalidLevel('hexa-fit-1: has no figure'));
    });

    // APP-05 fit_level #04
    test('should_fail_with_invalid_level_when_pieces_are_missing', () {
      // Arrange
      final builder = FitLevelBuilder(id)
          .withFigure(figure)
          .withThresholds(docLimits);

      // Act
      final reason = invalidBecause(builder);

      // Assert
      expect(reason, const InvalidLevel('hexa-fit-1: has no pieces'));
    });

    // APP-05 fit_level #05
    test('should_fail_with_invalid_level_when_two_pieces_share_an_id', () {
      // Arrange
      final builder = FitLevelBuilder(id)
          .withFigure(figure)
          .addPiece(triple, line3)
          .addPiece(triple, line2)
          .withThresholds(docLimits);

      // Act
      final reason = invalidBecause(builder);

      // Assert
      expect(reason, const InvalidLevel('hexa-fit-1: two pieces share an id'));
    });

    // APP-05 fit_level #06
    test(
      'should_fail_with_invalid_level_when_piece_area_differs_from_figure_area',
      () {
        // Arrange: the pieces cover 3 + 1 = 4 cells, the figure has 5
        final builder = FitLevelBuilder(id)
            .withFigure(figure)
            .addPiece(triple, line3)
            .addPiece(domino, Piece(const [HexCoord.origin]))
            .withThresholds(docLimits);

        // Act
        final reason = invalidBecause(builder);

        // Assert
        expect(
          reason,
          const InvalidLevel(
            'hexa-fit-1: the pieces cover 4 cells, the figure has 5',
          ),
        );
      },
    );

    // APP-05 fit_level #07
    test('should_fail_with_invalid_level_when_star_limits_are_missing', () {
      // Arrange
      final builder = FitLevelBuilder(id)
          .withFigure(figure)
          .addPiece(triple, line3)
          .addPiece(domino, line2);

      // Act
      final reason = invalidBecause(builder);

      // Assert
      expect(reason, const InvalidLevel('hexa-fit-1: has no star limits'));
    });

    // APP-05 fit_level #08
    test(
      'should_fail_with_invalid_level_when_star_limits_are_not_positive',
      () {
        // Arrange
        final noMoves = validBuilder().withThresholds(
          const StarThresholds(maxMoves: 0, maxTime: Duration(seconds: 60)),
        );
        final noTime = validBuilder().withThresholds(
          const StarThresholds(maxMoves: 10, maxTime: Duration.zero),
        );

        // Act
        final reasons = [invalidBecause(noMoves), invalidBecause(noTime)];

        // Assert
        expect(
          reasons,
          everyElement(
            const InvalidLevel('hexa-fit-1: star limits must be positive'),
          ),
        );
      },
    );

    // APP-05 fit_level #09
    test('should_accept_the_level_when_pieces_have_the_right_area_but_cannot_cover_it', () {
      // Arrange: a line of three and a domino cannot fill five scattered
      // cells, but the builder only checks the area (the designer's job)
      final builder = FitLevelBuilder(id)
          .withFigure(const [
            HexCoord(0, 0),
            HexCoord(5, 5),
            HexCoord(9, 9),
            HexCoord(-4, 7),
            HexCoord(7, -3),
          ])
          .addPiece(triple, line3)
          .addPiece(domino, line2)
          .withThresholds(docLimits);

      // Act
      final level = levelFrom(builder);

      // Assert
      expect(level.pieces, hasLength(2));
    });
  });
}
