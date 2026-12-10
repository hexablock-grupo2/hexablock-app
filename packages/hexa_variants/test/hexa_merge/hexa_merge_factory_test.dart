import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/pickers.dart';
import '../support/support.dart';

typedef _MergeSession = GameSession<NumberTile, Slide, MergeState>;

void main() {
  const seed = 2026;

  /// Plays the first slide that changes the board until the game is over or
  /// [maxMoves] is reached. Answers the sum of the merged values.
  int playFirstSlides(_MergeSession session, {int maxMoves = 5000}) {
    var merged = 0;
    for (var i = 0; i < maxMoves; i++) {
      if (session.current().outcome != GameOutcome.inProgress) {
        break;
      }
      final turn = playOn(
        session,
        firstLegalSlide(session.current().state),
        afterStart(i + 1),
      );
      merged += turn.events.whereType<TileMerged>().fold(
        0,
        (sum, event) => sum + event.value,
      );
    }
    return merged;
  }

  group('identity and configuration', () {
    // APP-04 merge_factory #01
    test('should_report_hexa_merge_when_asked_for_its_game_id', () {
      // Arrange
      const factory = HexaMergeFactory();

      // Act
      final id = factory.gameId();

      // Assert
      expect(id, const GameId('hexa-merge'));
      expect(HexaMergeFactory.id, id);
    });

    // APP-04 merge_factory #02
    test('should_have_no_level_when_playing_merge', () {
      // Arrange
      const factory = HexaMergeFactory();

      // Act
      final level = factory.levelId();

      // Assert
      expect(level.isPresent, isFalse);
    });

    // APP-04 merge_factory #03
    test('should_build_radius_two_board_when_factory_uses_defaults', () {
      // Arrange
      const factory = HexaMergeFactory();

      // Act
      final state = factory.createSession(seed, gameStart).current().state;

      // Assert
      expect(cellCount(state.board()), 19);
      expect(state.board().isEmptyAt(const HexCoord(3, 0)), isFalse);
    });

    // APP-04 merge_factory #04
    test('should_build_radius_three_board_when_radius_is_configured', () {
      // Arrange
      const factory = HexaMergeFactory(radius: 3);

      // Act
      final state = factory.createSession(seed, gameStart).current().state;

      // Assert
      expect(cellCount(state.board()), 37);
    });

    // APP-04 merge_factory #05
    test('should_offer_one_undo_and_no_redo_or_timer_when_playing_merge', () {
      // Arrange
      final session = const HexaMergeFactory().createSession(seed, gameStart);

      // Act
      final undo = session.undoable();
      final redo = session.redoable();
      final timer = session.timed();

      // Assert
      expect(undo.isPresent, isTrue);
      expect(redo.isPresent, isFalse);
      expect(timer.isPresent, isFalse);
    });
  });

  group('start of a game', () {
    // APP-04 merge_factory #06
    test('should_start_with_two_tiles_of_two_or_four_when_game_begins', () {
      // Arrange
      const factory = HexaMergeFactory();

      // Act
      final session = factory.createSession(seed, gameStart);

      // Assert
      final tiles = cellsOf(session.current().state.board()).values;
      expect(tiles, hasLength(2));
      expect(tiles.map((tile) => tile.value), everyElement(anyOf(2, 4)));
      expect(session.current().score, Score.zero);
      expect(session.current().outcome, GameOutcome.inProgress);
    });

    // APP-04 merge_factory #07
    test('should_spawn_same_tile_at_same_cell_when_seed_is_same', () {
      // Arrange
      const factory = HexaMergeFactory();
      final first = factory.createSession(seed, gameStart);
      final second = factory.createSession(seed, gameStart);
      final slide = firstLegalSlide(first.current().state);

      // Act
      final firstTurn = playOn(first, slide, afterStart(1));
      final secondTurn = playOn(second, slide, afterStart(1));

      // Assert
      final firstSpawn = firstTurn.events.whereType<TileSpawned>().single;
      final secondSpawn = secondTurn.events.whereType<TileSpawned>().single;
      expect(firstSpawn.at, secondSpawn.at);
      expect(firstSpawn.value, secondSpawn.value);
      expect(
        cellsOf(first.current().state.board()),
        cellsOf(second.current().state.board()),
      );
    });

    // APP-04 merge_factory #08
    test('should_start_with_different_boards_when_seeds_differ', () {
      // Arrange
      const factory = HexaMergeFactory();

      // Act
      final boards = {
        for (var seed = 1; seed <= 10; seed++)
          cellsOf(
            factory.createSession(seed, gameStart).current().state.board(),
          ).toString(),
      };

      // Assert
      expect(boards.length, greaterThan(1));
    });

    // APP-04 merge_factory #09
    test('should_spawn_a_four_one_time_in_ten_when_many_tiles_are_drawn', () {
      // Arrange
      const factory = HexaMergeFactory();
      const games = 300;

      // Act
      final tiles = [
        for (var seed = 1; seed <= games; seed++)
          ...cellsOf(
            factory.createSession(seed, gameStart).current().state.board(),
          ).values,
      ];

      // Assert: 600 tiles, about 60 fours; a 50-50 draw would give about 300
      final fours = tiles.where((tile) => tile.value == 4).length;
      expect(tiles, hasLength(2 * games));
      expect(fours, inInclusiveRange(35, 90));
    });
  });

  group('undo', () {
    // APP-04 merge_factory #10
    test('should_go_back_to_the_board_before_the_slide_when_undone', () {
      // Arrange
      final session = const HexaMergeFactory().createSession(seed, gameStart);
      final before = cellsOf(session.current().state.board());
      final undo = valueOf(session.undoable());
      final slide = firstLegalSlide(session.current().state);
      final turn = playOn(session, slide, afterStart(1));

      // Act
      final result = undo.undo();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(cellsOf(session.current().state.board()), before);
      expect(session.current().score, Score.zero);
      expect(turn.snapshot.moves, 1);
      expect(session.current().moves, 2);
      expect(session.current().undos, 1);
    });

    // APP-04 merge_factory #11
    test('should_refuse_with_nothing_to_undo_when_no_move_was_played', () {
      // Arrange
      final session = const HexaMergeFactory().createSession(seed, gameStart);
      final undo = valueOf(session.undoable());

      // Act
      final reason = refusedWith(undo.undo());

      // Assert
      expect(undo.canUndo(), isFalse);
      expect(reason, GameSession.nothingToUndo);
    });

    // APP-04 merge_factory #12
    test('should_allow_one_undo_per_game_when_playing_merge', () {
      // Arrange
      final session = const HexaMergeFactory().createSession(seed, gameStart);
      final undo = valueOf(session.undoable());
      playOn(session, firstLegalSlide(session.current().state), afterStart(1));
      expect(undo.undo().isSuccess, isTrue);
      playOn(session, firstLegalSlide(session.current().state), afterStart(2));

      // Act
      final reason = refusedWith(undo.undo());

      // Assert
      expect(undo.canUndo(), isFalse);
      expect(reason, GameSession.noUndosLeft);
    });

    // APP-04 merge_factory #13
    test('should_undo_only_the_last_slide_when_two_were_played', () {
      // Arrange
      final session = const HexaMergeFactory().createSession(seed, gameStart);
      final undo = valueOf(session.undoable());
      playOn(session, firstLegalSlide(session.current().state), afterStart(1));
      final afterFirst = cellsOf(session.current().state.board());
      playOn(session, firstLegalSlide(session.current().state), afterStart(2));

      // Act
      final result = undo.undo();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(cellsOf(session.current().state.board()), afterFirst);
      expect(undo.canUndo(), isFalse);
    });
  });

  group('scoring configuration', () {
    // APP-04 merge_factory #14
    test('should_double_the_points_when_scoring_is_a_double_bonus', () {
      // Arrange
      final normal = const HexaMergeFactory().createSession(seed, gameStart);
      final doubled = HexaMergeFactory(
        scoring: BonusMultiplierScoring<MergeState>(const MergeScoring(), 2),
      ).createSession(seed, gameStart);

      // Act
      final mergedValues = playFirstSlides(normal, maxMoves: 40);
      playFirstSlides(doubled, maxMoves: 40);

      // Assert
      expect(mergedValues, greaterThan(0));
      expect(normal.current().score, Score(mergedValues));
      expect(doubled.current().score, Score(2 * mergedValues));
    });
  });

  group('end of the game', () {
    // APP-04 merge_factory #15
    test('should_lose_and_record_the_score_when_no_slide_is_left', () {
      // Arrange
      final session = const HexaMergeFactory().createSession(seed, gameStart);

      // Act
      final mergedValues = playFirstSlides(session);

      // Assert
      final current = session.current();
      final result = valueOf(session.result());
      expect(current.outcome, GameOutcome.defeat);
      expect(current.score, Score(mergedValues));
      expect(result.outcome, GameOutcome.defeat);
      expect(result.score, current.score);
      expect(result.gameId, HexaMergeFactory.id);
      expect(result.levelId.isPresent, isFalse);
      expect(result.stars.isPresent, isFalse);
    });

    // APP-04 merge_factory #16
    test('should_refuse_moves_and_undo_when_the_game_is_over', () {
      // Arrange
      final session = const HexaMergeFactory().createSession(seed, gameStart);
      playFirstSlides(session);

      // Act
      final move = refusedWith(
        session.play(const Slide(HexDirection.east), afterStart(9000)),
      );
      final undo = refusedWith(valueOf(session.undoable()).undo());

      // Assert
      expect(move.code, 'game-finished');
      expect(undo.code, 'game-finished');
    });
  });
}
