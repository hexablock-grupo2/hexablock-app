import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/fit_fixture.dart';
import '../support/support.dart';

void main() {
  final emptyState = FitState(
    HexBoard<PieceId>.empty(FigureShape(const [HexCoord(0, 0)])),
    pieces: const [],
  );
  const finished = [GameOver(GameOutcome.victory)];
  const stars = ScoreStarRating(FitScoring.starLimits);

  /// The points of a level finished after [moves] and [elapsed].
  Score pointsOf(
    int moves,
    Duration elapsed, {
    StarThresholds thresholds = docLimits,
  }) => FitScoring(thresholds).score(
    emptyState,
    emptyState,
    finished,
    PlayStats(moves: moves, elapsed: elapsed),
  );

  /// Plays the level of the test fixture to the end with [moves] moves in
  /// all, the last one at [seconds] seconds. Every extra move turns the
  /// domino one step and back, so the pieces end up where they should.
  GameSession<PieceId, FitMove, FitState> finishWith(int moves, int seconds) {
    final session = fitSession();
    for (var i = 0; i < (moves - 2) ~/ 2; i++) {
      playOn(
        session,
        const RotateFitPiece(domino, RotationDirection.clockwise),
        afterStart(1),
      );
      playOn(
        session,
        const RotateFitPiece(domino, RotationDirection.counterclockwise),
        afterStart(1),
      );
    }
    playOn(session, placeTriple, afterStart(2));
    playOn(session, placeDomino, afterStart(seconds));
    return session;
  }

  group('FitScoring', () {
    // APP-05 fit_scoring #01
    test('should_give_no_points_when_the_level_is_not_finished', () {
      // Arrange
      const scoring = FitScoring(docLimits);

      // Act
      final points = scoring.score(
        emptyState,
        emptyState,
        const [],
        const PlayStats(moves: 3, elapsed: Duration(seconds: 5)),
      );

      // Assert
      expect(points, Score.zero);
    });

    // APP-05 fit_scoring #02
    test('should_give_a_thousand_points_when_both_goals_are_missed', () {
      // Arrange
      const moves = 11;
      const elapsed = Duration(milliseconds: 60001);

      // Act
      final points = pointsOf(moves, elapsed);

      // Assert
      expect(points, const Score(1000));
    });

    // APP-05 fit_scoring #03
    test(
      'should_give_five_hundred_per_goal_when_the_limits_are_met_exactly',
      () {
        // Arrange
        const moves = 10;
        const elapsed = Duration(seconds: 60);

        // Act
        final points = pointsOf(moves, elapsed);

        // Assert: nothing is left over, so only the 500 of each goal
        expect(points, const Score(1000 + 500 + 500));
      },
    );

    // APP-05 fit_scoring #04
    test(
      'should_add_the_share_of_moves_left_when_finishing_within_the_moves',
      () {
        // Arrange: 4 of 10 moves used; the time is missed
        const moves = 4;
        const elapsed = Duration(seconds: 61);

        // Act
        final points = pointsOf(moves, elapsed);

        // Assert: 400 x 6 / 10 = 240
        expect(points, const Score(1000 + 500 + 240));
      },
    );

    // APP-05 fit_scoring #05
    test(
      'should_add_the_share_of_time_left_when_finishing_within_the_time',
      () {
        // Arrange: 15 of 60 seconds used; the moves are missed
        const moves = 11;
        const elapsed = Duration(seconds: 15);

        // Act
        final points = pointsOf(moves, elapsed);

        // Assert: 400 x 45 / 60 = 300
        expect(points, const Score(1000 + 500 + 300));
      },
    );

    // APP-05 fit_scoring #06
    test(
      'should_round_the_extra_points_down_when_the_division_is_not_exact',
      () {
        // Arrange: 5 of 7 moves left is 400 x 5 / 7 = 285.7
        const thresholds = StarThresholds(
          maxMoves: 7,
          maxTime: Duration(seconds: 60),
        );

        // Act
        final points = pointsOf(2, Duration.zero, thresholds: thresholds);

        // Assert: the time goal gives its 500 and the whole 400
        expect(points, const Score(1000 + 500 + 285 + 500 + 400));
      },
    );

    // APP-05 fit_scoring #07
    test('should_use_the_limits_of_the_level_when_scoring', () {
      // Arrange: a tight level of 4 moves and 10 seconds
      const tight = StarThresholds(maxMoves: 4, maxTime: Duration(seconds: 10));

      // Act
      final points = pointsOf(2, const Duration(seconds: 5), thresholds: tight);

      // Assert: 400 x 2 / 4 = 200 and 400 x 5 / 10 = 200
      expect(points, const Score(1000 + 500 + 200 + 500 + 200));
    });
  });

  group('stars', () {
    // APP-05 fit_scoring #08
    test('should_give_a_star_for_each_thousand_five_hundred_step_when_rating_points', () {
      // Arrange
      const cases = {
        999: 0,
        1000: 1,
        1499: 1,
        1500: 2,
        1999: 2,
        2000: 3,
        2800: 3,
      };

      // Act
      final rated = {
        for (final points in cases.keys) points: stars.rate(Score(points)),
      };

      // Assert
      expect(rated, cases);
    });

    // APP-05 fit_scoring #09
    test('should_give_one_star_for_finishing_when_both_goals_are_missed', () {
      // Arrange
      final points = pointsOf(11, const Duration(seconds: 61));

      // Act
      final rating = stars.rate(points);

      // Assert
      expect(rating, 1);
    });

    // APP-05 fit_scoring #10
    test(
      'should_give_two_stars_when_only_the_best_extra_of_one_goal_is_earned',
      () {
        // Arrange: one move and the time missed: the most extra of one goal
        final points = pointsOf(1, const Duration(seconds: 61));

        // Act
        final rating = stars.rate(points);

        // Assert: the extra points (up to 400) never add up to a whole goal
        expect(points, const Score(1000 + 500 + 360));
        expect(rating, 2);
      },
    );

    // APP-05 fit_scoring #11
    test('should_give_three_stars_when_both_goals_are_reached', () {
      // Arrange
      final points = pointsOf(10, const Duration(seconds: 60));

      // Act
      final rating = stars.rate(points);

      // Assert
      expect(rating, 3);
    });
  });

  group('the example of docs/SCORING.md', () {
    // APP-05 fit_scoring #12
    test('should_match_scoring_doc_example_when_ana_finishes', () {
      // Arrange
      final session = finishWith(8, 30);

      // Act
      final result = valueOf(session.result());

      // Assert: 1000 + (500 + 80) + (500 + 200)
      expect(result.score, const Score(2280));
      expect(result.stars, const Optional.of(3));
      expect(session.current().moves, 8);
    });

    // APP-05 fit_scoring #13
    test('should_match_scoring_doc_example_when_luis_finishes', () {
      // Arrange
      final session = finishWith(10, 54);

      // Act
      final result = valueOf(session.result());

      // Assert: 1000 + (500 + 0) + (500 + 40)
      expect(result.score, const Score(2040));
      expect(result.stars, const Optional.of(3));
      expect(session.current().moves, 10);
    });

    // APP-05 fit_scoring #14
    test('should_match_scoring_doc_example_when_bea_finishes', () {
      // Arrange
      final session = finishWith(14, 30);

      // Act
      final result = valueOf(session.result());

      // Assert: 1000 + 0 + (500 + 200)
      expect(result.score, const Score(1700));
      expect(result.stars, const Optional.of(2));
      expect(session.current().moves, 14);
    });
  });

  group('time and moves', () {
    // APP-05 fit_scoring #15
    test('should_not_count_paused_time_when_scoring', () {
      // Arrange: 20 seconds of play, a pause of two minutes, 10 more seconds
      final session = fitSession();
      playOn(session, placeTriple, afterStart(10));
      expect(session.pause(afterStart(20)).isSuccess, isTrue);
      expect(session.resume(afterStart(140)).isSuccess, isTrue);

      // Act
      playOn(session, placeDomino, afterStart(150));

      // Assert: 30 seconds played and 2 moves: 1000 + (500 + 320) + (500 + 200)
      final result = valueOf(session.result());
      expect(result.score, const Score(1000 + 500 + 320 + 500 + 200));
    });

    // APP-05 fit_scoring #16
    test('should_count_place_remove_rotate_undo_redo_as_moves', () {
      // Arrange
      final session = fitSession();
      final undo = valueOf(session.undoable());
      final redo = valueOf(session.redoable());
      final counted = <int>[];

      // Act
      playOn(session, placeTriple, afterStart(1));
      counted.add(session.current().moves);
      playOn(session, const RemoveFitPiece(triple), afterStart(2));
      counted.add(session.current().moves);
      playOn(
        session,
        const RotateFitPiece(domino, RotationDirection.clockwise),
        afterStart(3),
      );
      counted.add(session.current().moves);
      expect(undo.undo().isSuccess, isTrue);
      counted.add(session.current().moves);
      expect(redo.redo().isSuccess, isTrue);
      counted.add(session.current().moves);

      // Assert
      expect(counted, [1, 2, 3, 4, 5]);
    });

    // APP-05 fit_scoring #17
    test(
      'should_score_every_move_when_undo_and_redo_are_used_before_finishing',
      () {
        // Arrange
        final session = fitSession();
        final undo = valueOf(session.undoable());
        final redo = valueOf(session.redoable());
        playOn(session, placeTriple, afterStart(1));
        expect(undo.undo().isSuccess, isTrue);
        expect(redo.redo().isSuccess, isTrue);

        // Act
        playOn(session, placeDomino, afterStart(30));

        // Assert: 4 moves of 10 and 30 of 60 seconds
        final result = valueOf(session.result());
        expect(result.score, const Score(1000 + 500 + 240 + 500 + 200));
      },
    );

    // APP-05 fit_scoring #18
    test(
      'should_stay_at_zero_points_while_playing_when_the_level_is_not_finished',
      () {
        // Arrange
        final session = fitSession();

        // Act
        playOn(session, placeTriple, afterStart(1));
        playOn(session, const RemoveFitPiece(triple), afterStart(2));

        // Assert
        expect(session.current().score, Score.zero);
        expect(session.result().isPresent, isFalse);
      },
    );
  });
}
