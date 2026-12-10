import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/pickers.dart';
import '../support/support.dart';

typedef _LinesSession = GameSession<TileColor, PlacePiece, LinesState>;

void main() {
  const seed = 2026;
  final single = Piece(const [HexCoord.origin]);

  int areaOf(ColoredPiece piece) =>
      piece.shape.placedAt(HexCoord.origin).length;

  /// Plays the first placement that fits until the game is over or
  /// [maxMoves] is reached.
  void playFirstFits(_LinesSession session, {int maxMoves = 2000}) {
    for (var i = 0; i < maxMoves; i++) {
      if (session.current().outcome != GameOutcome.inProgress) {
        return;
      }
      playOn(
        session,
        firstLegalPlacement(session.current().state),
        afterStart(i + 1),
      );
    }
  }

  group('identity and configuration', () {
    // APP-04 lines_factory #01
    test('should_report_hexa_lines_when_asked_for_its_game_id', () {
      // Arrange
      final factory = HexaLinesFactory();

      // Act
      final id = factory.gameId();

      // Assert
      expect(id, const GameId('hexa-lines'));
      expect(HexaLinesFactory.id, id);
    });

    // APP-04 lines_factory #02
    test('should_have_no_level_when_playing_lines', () {
      // Arrange
      final factory = HexaLinesFactory();

      // Act
      final level = factory.levelId();

      // Assert
      expect(level.isPresent, isFalse);
    });

    // APP-04 lines_factory #03
    test('should_offer_no_undo_redo_or_timer_when_playing_lines', () {
      // Arrange
      final session = HexaLinesFactory().createSession(seed, gameStart);

      // Act
      final undo = session.undoable();
      final redo = session.redoable();
      final timer = session.timed();

      // Assert
      expect(undo.isPresent, isFalse);
      expect(redo.isPresent, isFalse);
      expect(timer.isPresent, isFalse);
    });

    // APP-04 lines_factory #04
    test('should_build_radius_four_board_when_factory_uses_defaults', () {
      // Arrange
      final factory = HexaLinesFactory();

      // Act
      final state = factory.createSession(seed, gameStart).current().state;

      // Assert
      expect(cellCount(state.board()), 61);
    });

    // APP-04 lines_factory #05
    test('should_build_radius_five_board_when_radius_is_configured', () {
      // Arrange
      final factory = HexaLinesFactory(radius: 5);

      // Act
      final state = factory.createSession(seed, gameStart).current().state;

      // Assert
      expect(cellCount(state.board()), 91);
    });
  });

  group('pieces', () {
    // APP-04 lines_factory #06
    test(
      'should_offer_shapes_of_one_to_five_cells_when_catalog_is_standard',
      () {
        // Arrange
        final catalog = HexaLinesFactory.standardCatalog();

        // Act
        final areas = catalog.map(
          (shape) => shape.placedAt(HexCoord.origin).length,
        );

        // Assert
        expect(catalog, hasLength(16));
        expect(areas.toSet(), {1, 2, 3, 4, 5});
      },
    );

    // APP-04 lines_factory #07
    test(
      'should_start_with_a_full_tray_and_an_empty_board_when_game_begins',
      () {
        // Arrange
        final factory = HexaLinesFactory();

        // Act
        final state = factory.createSession(seed, gameStart).current().state;

        // Assert
        expect(state.tray, hasLength(3));
        expect(state.tray.map(areaOf), everyElement(inInclusiveRange(1, 5)));
        expect(cellsOf(state.board()), isEmpty);
        expect(state.streak, 0);
      },
    );

    // APP-04 lines_factory #08
    test('should_draw_same_tray_when_seed_is_same', () {
      // Arrange
      final factory = HexaLinesFactory();

      // Act
      final first = factory.createSession(seed, gameStart).current().state;
      final second = factory.createSession(seed, gameStart).current().state;

      // Assert
      expect(first.tray, second.tray);
    });

    // APP-04 lines_factory #09
    test('should_draw_different_trays_when_seeds_differ', () {
      // Arrange
      final factory = HexaLinesFactory();

      // Act
      final trays = {
        for (var seed = 1; seed <= 10; seed++)
          factory
              .createSession(seed, gameStart)
              .current()
              .state
              .tray
              .toString(),
      };

      // Assert
      expect(trays.length, greaterThan(1));
    });

    // APP-04 lines_factory #10
    test('should_draw_only_catalog_shapes_when_catalog_is_configured', () {
      // Arrange
      final factory = HexaLinesFactory(catalog: Optional.of([single]));
      final session = factory.createSession(seed, gameStart);

      // Act: three moves use the whole tray, so a new one is drawn
      final firstTray = session.current().state.tray;
      for (var i = 0; i < 3; i++) {
        playOn(
          session,
          firstLegalPlacement(session.current().state),
          afterStart(i + 1),
        );
      }
      final secondTray = session.current().state.tray;

      // Assert
      expect(firstTray.map((piece) => piece.shape), everyElement(single));
      expect(secondTray, hasLength(3));
      expect(secondTray.map((piece) => piece.shape), everyElement(single));
    });

    // APP-04 lines_factory #11
    test('should_draw_every_colour_when_many_pieces_are_drawn', () {
      // Arrange
      final factory = HexaLinesFactory();

      // Act
      final colours = {
        for (var seed = 1; seed <= 20; seed++)
          ...factory
              .createSession(seed, gameStart)
              .current()
              .state
              .tray
              .map((piece) => piece.color),
      };

      // Assert
      expect(colours, TileColor.values.toSet());
    });
  });

  group('scoring configuration', () {
    // APP-04 lines_factory #12
    test('should_triple_the_points_when_scoring_is_a_triple_bonus', () {
      // Arrange
      final factory = HexaLinesFactory(
        catalog: Optional.of([single]),
        scoring: BonusMultiplierScoring<LinesState>(const LinesScoring(), 3),
      );
      final session = factory.createSession(seed, gameStart);

      // Act
      final turn = playOn(
        session,
        firstLegalPlacement(session.current().state),
        afterStart(1),
      );

      // Assert: one cell placed, no line cleared: 1 point, tripled
      expect(turn.snapshot.score, const Score(3));
    });
  });

  group('end of the game', () {
    // APP-04 lines_factory #13
    test('should_lose_and_record_the_score_when_no_piece_fits', () {
      // Arrange
      final session = HexaLinesFactory(radius: 2)
          .createSession(seed, gameStart);

      // Act
      playFirstFits(session);

      // Assert
      final current = session.current();
      final result = valueOf(session.result());
      expect(current.outcome, GameOutcome.defeat);
      expect(current.score.points, greaterThan(0));
      expect(result.outcome, GameOutcome.defeat);
      expect(result.score, current.score);
      expect(result.gameId, HexaLinesFactory.id);
      expect(result.levelId.isPresent, isFalse);
      expect(result.stars.isPresent, isFalse);
    });

    // APP-04 lines_factory #14
    test('should_refuse_moves_when_the_game_is_over', () {
      // Arrange
      final session = HexaLinesFactory(radius: 2)
          .createSession(seed, gameStart);
      playFirstFits(session);

      // Act
      final reason = refusedWith(
        session.play(const PlacePiece(0, HexCoord.origin), afterStart(9000)),
      );

      // Assert
      expect(reason.code, 'game-finished');
    });
  });
}
