import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/board_helpers.dart';
import '../support/fake_variant.dart';
import '../support/recording_listener.dart';
import '../support/result_helpers.dart';

typedef PebbleSession = GameSession<Pebble, DropPebble, PebbleState>;

final t0 = DateTime.utc(2026, 12, 10, 12);

/// The codes the session answers while paused or once the game is over.
const gamePaused = RejectionReason('game-paused');
const gameFinished = RejectionReason('game-finished');

/// The cells of the 7-cell board, in the order the tests fill them.
const cells = [
  HexCoord(0, 0),
  HexCoord(1, 0),
  HexCoord(0, 1),
  HexCoord(-1, 1),
  HexCoord(-1, 0),
  HexCoord(0, -1),
  HexCoord(1, -1),
];

/// Pebbles of weight 1, 2, 3… so a score tells which moves were played.
const countingPieces = [
  Pebble(1),
  Pebble(2),
  Pebble(3),
  Pebble(4),
  Pebble(5),
  Pebble(6),
  Pebble(7),
];

VariantCapabilities fitLike() => VariantCapabilities(
  undo: const Optional.of(UnlimitedUndo()),
  redo: true,
  timed: true,
);

VariantCapabilities mergeLike({int uses = 1}) =>
    VariantCapabilities(undo: Optional.of(LimitedUndo(moves: 1, uses: uses)));

PebbleFactory factoryWith({
  int radius = 1,
  VariantCapabilities? capabilities,
  Optional<IStarRating> starRating = const Optional.empty(),
  Optional<LevelId> level = const Optional.empty(),
  List<Pebble> pieces = countingPieces,
  bool fixedPieces = true,
}) => PebbleFactory(
  radius: radius,
  capabilities: capabilities,
  starRating: starRating,
  level: level,
  pieces: pieces,
  fixedPieces: fixedPieces,
);

/// Plays the cell at [index] of [cells] at [at].
Result<PlayedTurn<PebbleState>, RejectionReason> drop(
  PebbleSession session,
  int index, [
  DateTime? at,
]) => session.play(DropPebble(cells[index]), at ?? t0);

IUndoable undoOf(PebbleSession session) => switch (session.undoable()) {
  Present(:final value) => value,
  Empty() => fail('the session has no undo'),
};

IRedoable redoOf(PebbleSession session) => switch (session.redoable()) {
  Present(:final value) => value,
  Empty() => fail('the session has no redo'),
};

ITimed timerOf(PebbleSession session) => switch (session.timed()) {
  Present(:final value) => value,
  Empty() => fail('the session has no stopwatch'),
};

int occupiedCount(PebbleSession session) =>
    occupiedCells(session.current().state.board()).length;

void main() {
  group('play', () {
    test('should_apply_move_and_score_when_session_is_playing', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);

      // Act
      final turn = successOf(drop(session, 0));

      // Assert
      expect(turn.snapshot.moves, 1);
      expect(session.current().moves, 1);
      expect(session.current().score, const Score(1));
      expect(occupiedCount(session), 1);
    });

    test('should_keep_game_unchanged_when_rules_reject_the_move', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);
      final before = session.current();

      // Act
      final result = session.play(const DropPebble(HexCoord(9, 9)), t0);

      // Assert
      expect(failureOf(result), PebbleRules.offBoard);
      expect(session.current(), same(before));
      expect(session.current().moves, 0);
    });

    test('should_reject_with_cell_taken_when_cell_is_occupied', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);
      successOf(drop(session, 0));

      // Act
      final result = drop(session, 0);

      // Assert
      expect(failureOf(result), PebbleRules.cellTaken);
      expect(session.current().moves, 1);
    });

    test('should_not_record_a_rejected_move_when_undo_is_asked', () {
      // Arrange
      final session = factoryWith(capabilities: fitLike())
          .createSession(42, t0);
      successOf(drop(session, 0));
      final rejected = drop(session, 0);

      // Act
      final first = undoOf(session).undo();
      final second = undoOf(session).undo();

      // Assert
      expect(rejected.isSuccess, isFalse);
      expect(first.isSuccess, isTrue);
      expect(failureOf(second), GameSession.nothingToUndo);
      expect(occupiedCount(session), 0);
    });

    test('should_notify_listeners_when_the_session_plays', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);
      final listener = RecordingListener();
      session.addListener(listener);

      // Act
      successOf(drop(session, 0));
      final rejected = drop(session, 0);

      // Assert
      expect(rejected.isSuccess, isFalse);
      expect(listener.names, ['pebble-placed', 'move-rejected']);
    });
  });

  group('check', () {
    test('should_answer_like_the_rules_when_a_move_is_checked', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);
      successOf(drop(session, 0));

      // Act
      final taken = session.check(DropPebble(cells[0]));
      final free = session.check(DropPebble(cells[1]));

      // Assert
      expect(failureOf(taken), PebbleRules.cellTaken);
      expect(free.isSuccess, isTrue);
    });

    test('should_use_no_random_number_when_a_move_is_checked', () {
      // Arrange
      final session = factoryWith(fixedPieces: false).createSession(42, t0);
      final seedBefore = session.seedToContinue();

      // Act
      for (final cell in cells) {
        successOf(session.check(DropPebble(cell)));
      }

      // Assert
      expect(session.seedToContinue(), seedBefore);
    });

    test('should_tell_no_listener_when_a_move_is_checked', () {
      // Arrange
      final session = factoryWith(radius: 0).createSession(42, t0);
      final listener = RecordingListener();
      session.addListener(listener);

      // Act
      successOf(session.check(DropPebble(cells[0])));
      final refused = session.check(const DropPebble(HexCoord(9, 9)));

      // Assert
      expect(refused.isSuccess, isFalse);
      expect(listener.names, isEmpty);
    });

    test('should_change_nothing_when_a_move_is_checked', () {
      // Arrange
      final session = factoryWith(capabilities: fitLike())
          .createSession(42, t0);
      successOf(drop(session, 0));
      successOf(drop(session, 1));
      successOf(undoOf(session).undo());
      final before = session.current();

      // Act
      successOf(session.check(DropPebble(cells[2])));
      final refused = session.check(DropPebble(cells[0]));

      // Assert
      expect(refused.isSuccess, isFalse);
      expect(session.current(), same(before));
      expect(session.current().moves, 3);
      expect(session.current().undos, 1);
      expect(undoOf(session).canUndo(), isTrue);
      expect(redoOf(session).canRedo(), isTrue);
    });

    test('should_refuse_when_the_game_is_paused', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);
      successOf(session.pause(t0));

      // Act
      final result = session.check(DropPebble(cells[0]));

      // Assert
      expect(failureOf(result), gamePaused);
    });

    test('should_refuse_when_the_game_is_over_or_the_move_is_out_of_range', () {
      // Arrange
      final finished = factoryWith(radius: 0).createSession(42, t0);
      successOf(drop(finished, 0));
      final playing = factoryWith().createSession(42, t0);

      // Act
      final over = finished.check(DropPebble(cells[0]));
      final outOfRange = playing.check(const DropPebble(HexCoord(9, 9)));

      // Assert
      expect(failureOf(over), gameFinished);
      expect(failureOf(outOfRange), PebbleRules.offBoard);
    });
  });

  group('pause and clock', () {
    test('should_not_be_paused_when_a_game_starts', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);

      // Act
      final paused = session.isPaused();

      // Assert
      expect(paused, isFalse);
    });

    test('should_reject_with_game_paused_when_session_is_paused', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);
      successOf(session.pause(t0));

      // Act
      final result = drop(session, 0);

      // Assert
      expect(session.isPaused(), isTrue);
      expect(failureOf(result), gamePaused);
      expect(session.current().moves, 0);
    });

    test('should_accept_moves_again_when_resumed', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);
      successOf(session.pause(t0));
      successOf(session.resume(t0));

      // Act
      final result = drop(session, 0);

      // Assert
      expect(session.isPaused(), isFalse);
      expect(result.isSuccess, isTrue);
    });

    test('should_stay_paused_when_paused_twice', () {
      // Arrange
      final session = factoryWith(capabilities: fitLike())
          .createSession(42, t0);
      successOf(session.pause(t0.add(const Duration(seconds: 10))));

      // Act
      final again = session.pause(t0.add(const Duration(seconds: 50)));

      // Assert
      expect(again.isSuccess, isTrue);
      expect(session.isPaused(), isTrue);
      expect(
        timerOf(session).elapsed(t0.add(const Duration(seconds: 90))),
        const Duration(seconds: 10),
      );
    });

    test('should_keep_the_clock_when_resumed_while_playing', () {
      // Arrange
      final session = factoryWith(capabilities: fitLike())
          .createSession(42, t0);

      // Act
      final result = session.resume(t0.add(const Duration(seconds: 30)));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(
        timerOf(session).elapsed(t0.add(const Duration(seconds: 40))),
        const Duration(seconds: 40),
      );
    });

    test('should_count_time_from_the_start_when_the_variant_is_timed', () {
      // Arrange
      final session = factoryWith(capabilities: fitLike())
          .createSession(42, t0);

      // Act
      final elapsed = timerOf(session)
          .elapsed(t0.add(const Duration(seconds: 30)));

      // Assert
      expect(elapsed, const Duration(seconds: 30));
    });

    test('should_not_count_paused_time_when_resumed', () {
      // Arrange
      final session = factoryWith(capabilities: fitLike())
          .createSession(42, t0);
      successOf(session.pause(t0.add(const Duration(seconds: 10))));
      successOf(session.resume(t0.add(const Duration(seconds: 100))));

      // Act
      final elapsed = timerOf(session)
          .elapsed(t0.add(const Duration(seconds: 105)));

      // Assert
      expect(elapsed, const Duration(seconds: 15));
    });

    test('should_stop_the_clock_when_paused', () {
      // Arrange
      final session = factoryWith(capabilities: fitLike())
          .createSession(42, t0);
      successOf(session.pause(t0.add(const Duration(seconds: 10))));

      // Act
      final soon = timerOf(session)
          .elapsed(t0.add(const Duration(seconds: 11)));
      final later = timerOf(session).elapsed(t0.add(const Duration(hours: 5)));

      // Assert
      expect(soon, const Duration(seconds: 10));
      expect(later, const Duration(seconds: 10));
    });

    test('should_count_zero_when_the_clock_goes_back_before_the_start', () {
      // Arrange
      final session = factoryWith(capabilities: fitLike())
          .createSession(42, t0);

      // Act
      final elapsed = timerOf(session)
          .elapsed(t0.subtract(const Duration(minutes: 5)));

      // Assert
      expect(elapsed, Duration.zero);
    });

    test('should_give_scoring_the_played_time_without_pauses_when_a_move_follows_a_pause', () {
      // Arrange
      final factory = factoryWith();
      final session = factory.createSession(42, t0);
      successOf(session.pause(t0.add(const Duration(seconds: 10))));
      successOf(session.resume(t0.add(const Duration(seconds: 100))));

      // Act
      successOf(drop(session, 0, t0.add(const Duration(seconds: 105))));

      // Assert
      expect(factory.scoring.lastStats?.elapsed, const Duration(seconds: 15));
    });
  });

  group('game end', () {
    test('should_have_no_result_when_game_is_in_progress', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);
      successOf(drop(session, 0));

      // Act
      final result = session.result();

      // Assert
      expect(result.isPresent, isFalse);
    });

    test('should_keep_result_with_score_and_stars_when_game_ends', () {
      // Arrange
      final session = factoryWith(
        radius: 0,
        level: const Optional.of(LevelId('pebble-3')),
        starRating: const Optional.of(
          ScoreStarRating([Score(1), Score(3), Score(9)]),
        ),
        pieces: const [Pebble(3)],
      ).createSession(42, t0);

      // Act
      final turn = successOf(
        session.play(const DropPebble(HexCoord.origin), t0),
      );

      // Assert
      expect(turn.snapshot.outcome, GameOutcome.victory);
      final result = switch (session.result()) {
        Present(:final value) => value,
        Empty() => fail('the game is over, so it must have a result'),
      };
      expect(result.gameId, const GameId('pebbles'));
      expect(result.levelId, const Optional.of(LevelId('pebble-3')));
      expect(result.outcome, GameOutcome.victory);
      expect(result.score, const Score(3));
      expect(result.stars, const Optional.of(2));
    });

    test(
      'should_keep_result_without_stars_when_variant_has_no_star_rating',
      () {
        // Arrange
        final session = factoryWith(
          radius: 0,
          pieces: const [Pebble(3)],
        ).createSession(42, t0);

        // Act
        successOf(session.play(const DropPebble(HexCoord.origin), t0));

        // Assert
        final result = switch (session.result()) {
          Present(:final value) => value,
          Empty() => fail('the game is over, so it must have a result'),
        };
        expect(result.stars, const Optional<int>.empty());
        expect(result.levelId, const Optional<LevelId>.empty());
      },
    );

    test('should_keep_result_when_game_is_lost', () {
      // Arrange
      final session = factoryWith(pieces: const [Pebble(5), Pebble(0)])
          .createSession(42, t0);
      successOf(drop(session, 0));

      // Act
      final turn = successOf(drop(session, 1));

      // Assert
      expect(turn.snapshot.outcome, GameOutcome.defeat);
      final result = switch (session.result()) {
        Present(:final value) => value,
        Empty() => fail('the game is over, so it must have a result'),
      };
      expect(result.outcome, GameOutcome.defeat);
      expect(result.score, const Score(5));
    });

    test('should_reject_with_game_finished_when_game_is_over', () {
      // Arrange
      final session = factoryWith(radius: 0).createSession(42, t0);
      successOf(session.play(const DropPebble(HexCoord.origin), t0));

      // Act
      final result = session.play(const DropPebble(HexCoord.origin), t0);

      // Assert
      expect(failureOf(result), gameFinished);
    });

    test('should_refuse_pause_and_resume_when_game_is_over', () {
      // Arrange
      final session = factoryWith(radius: 0).createSession(42, t0);
      successOf(session.play(const DropPebble(HexCoord.origin), t0));

      // Act
      final pause = session.pause(t0);
      final resume = session.resume(t0);

      // Assert
      expect(failureOf(pause), gameFinished);
      expect(failureOf(resume), gameFinished);
      expect(session.isPaused(), isFalse);
    });

    test('should_keep_the_result_when_a_move_is_refused_after_the_end', () {
      // Arrange
      final session = factoryWith(radius: 0).createSession(42, t0);
      successOf(session.play(const DropPebble(HexCoord.origin), t0));
      final before = session.result();

      // Act
      final refused = session.play(const DropPebble(HexCoord.origin), t0);

      // Assert
      expect(refused.isSuccess, isFalse);
      expect(session.result(), before);
    });

    test('should_freeze_the_clock_when_game_ends', () {
      // Arrange
      final session = factoryWith(
        radius: 0,
        capabilities: fitLike(),
      ).createSession(42, t0);
      successOf(
        session.play(
          const DropPebble(HexCoord.origin),
          t0.add(const Duration(seconds: 20)),
        ),
      );

      // Act
      final elapsed = timerOf(session)
          .elapsed(t0.add(const Duration(minutes: 30)));

      // Assert
      expect(elapsed, const Duration(seconds: 20));
    });

    test('should_win_when_the_last_free_cell_is_filled', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);

      // Act
      final turns = [
        for (var i = 0; i < cells.length; i++) successOf(drop(session, i)),
      ];

      // Assert
      expect(
        turns.take(cells.length - 1).map((t) => t.snapshot.outcome),
        everyElement(GameOutcome.inProgress),
      );
      expect(turns.last.snapshot.outcome, GameOutcome.victory);
      expect(turns.last.snapshot.score, const Score(28));
      expect(session.result().isPresent, isTrue);
    });
  });

  group('capabilities', () {
    test('should_offer_no_undoable_when_variant_has_no_undo', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);

      // Act
      final undoable = session.undoable();
      final redoable = session.redoable();
      final timed = session.timed();

      // Assert
      expect(undoable.isPresent, isFalse);
      expect(redoable.isPresent, isFalse);
      expect(timed.isPresent, isFalse);
    });

    test('should_offer_undo_without_redo_when_variant_has_only_undo', () {
      // Arrange
      final session = factoryWith(capabilities: mergeLike())
          .createSession(42, t0);

      // Act
      final undoable = session.undoable();
      final redoable = session.redoable();

      // Assert
      expect(undoable.isPresent, isTrue);
      expect(redoable.isPresent, isFalse);
    });

    test('should_offer_undo_redo_and_stopwatch_when_variant_has_them_all', () {
      // Arrange
      final session = factoryWith(capabilities: fitLike())
          .createSession(42, t0);

      // Act
      final available = [
        session.undoable().isPresent,
        session.redoable().isPresent,
        session.timed().isPresent,
      ];

      // Assert
      expect(available, [true, true, true]);
    });

    test('should_throw_argument_error_when_redo_is_on_without_undo', () {
      // Arrange
      VariantCapabilities build() => VariantCapabilities(redo: true);

      // Act
      final act = build;

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_throw_argument_error_when_limited_undo_allows_no_moves', () {
      // Arrange
      LimitedUndo build() => LimitedUndo(moves: 0, uses: 1);

      // Act
      final act = build;

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_throw_argument_error_when_limited_undo_allows_no_uses', () {
      // Arrange
      LimitedUndo build() => LimitedUndo(moves: 1, uses: 0);

      // Act
      final act = build;

      // Assert
      expect(act, throwsArgumentError);
    });
  });

  group('undo and redo with no limit', () {
    PebbleSession fitSession() =>
        factoryWith(capabilities: fitLike()).createSession(42, t0);

    test('should_restore_previous_snapshot_when_undone', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(drop(session, 1));

      // Act
      final result = undoOf(session).undo();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(occupiedCount(session), 1);
      expect(session.current().score, const Score(1));
      expect(session.current().outcome, GameOutcome.inProgress);
    });

    test('should_count_undo_as_a_move_when_stats_are_read', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(drop(session, 1));

      // Act
      successOf(undoOf(session).undo());

      // Assert
      expect(session.current().moves, 3);
      expect(session.current().undos, 1);
    });

    test('should_reapply_move_when_redone', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(drop(session, 1));
      successOf(undoOf(session).undo());

      // Act
      final result = redoOf(session).redo();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(occupiedCount(session), 2);
      expect(session.current().score, const Score(3));
    });

    test('should_count_redo_as_a_move_but_not_as_an_undo_when_redone', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(undoOf(session).undo());

      // Act
      successOf(redoOf(session).redo());

      // Assert
      expect(session.current().moves, 3);
      expect(session.current().undos, 1);
    });

    test('should_answer_nothing_to_undo_when_no_move_was_played', () {
      // Arrange
      final session = fitSession();

      // Act
      final can = undoOf(session).canUndo();
      final result = undoOf(session).undo();

      // Assert
      expect(can, isFalse);
      expect(failureOf(result), GameSession.nothingToUndo);
      expect(session.current().moves, 0);
      expect(session.current().undos, 0);
    });

    test('should_answer_nothing_to_redo_when_nothing_was_undone', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));

      // Act
      final can = redoOf(session).canRedo();
      final result = redoOf(session).redo();

      // Assert
      expect(can, isFalse);
      expect(failureOf(result), GameSession.nothingToRedo);
      expect(occupiedCount(session), 1);
    });

    test('should_only_offer_redo_when_the_only_move_was_undone', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(undoOf(session).undo());

      // Act
      final canUndo = undoOf(session).canUndo();
      final canRedo = redoOf(session).canRedo();

      // Assert
      expect(canUndo, isFalse);
      expect(canRedo, isTrue);
    });

    test('should_forget_redo_when_a_new_move_is_played', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(drop(session, 1));
      successOf(undoOf(session).undo());
      successOf(drop(session, 2));

      // Act
      final can = redoOf(session).canRedo();
      final result = redoOf(session).redo();

      // Assert
      expect(can, isFalse);
      expect(failureOf(result), GameSession.nothingToRedo);
    });

    test('should_undo_every_move_when_policy_is_unlimited', () {
      // Arrange
      final session = fitSession();
      for (var i = 0; i < 5; i++) {
        successOf(drop(session, i));
      }

      // Act
      final results = [for (var i = 0; i < 5; i++) undoOf(session).undo()];
      final extra = undoOf(session).undo();

      // Assert
      expect(results.every((r) => r.isSuccess), isTrue);
      expect(occupiedCount(session), 0);
      expect(session.current().score, Score.zero);
      expect(session.current().undos, 5);
      expect(failureOf(extra), GameSession.nothingToUndo);
    });

    test('should_redo_every_undone_move_when_undone_several_times', () {
      // Arrange
      final session = fitSession();
      for (var i = 0; i < 3; i++) {
        successOf(drop(session, i));
      }
      for (var i = 0; i < 3; i++) {
        successOf(undoOf(session).undo());
      }

      // Act
      for (var i = 0; i < 3; i++) {
        successOf(redoOf(session).redo());
      }

      // Assert
      expect(occupiedCount(session), 3);
      expect(session.current().score, const Score(6));
      expect(redoOf(session).canRedo(), isFalse);
    });

    test(
      'should_count_every_undo_and_redo_as_a_move_when_the_next_turn_is_scored',
      () {
        // Arrange
        final factory = factoryWith(capabilities: fitLike());
        final session = factory.createSession(42, t0);
        successOf(drop(session, 0));
        successOf(drop(session, 1));
        successOf(undoOf(session).undo());

        // Act
        successOf(drop(session, 2));

        // Assert
        expect(factory.scoring.lastStats?.moves, 4);
      },
    );

    test('should_play_a_different_move_when_a_move_follows_an_undo', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(drop(session, 1));
      successOf(undoOf(session).undo());

      // Act
      final result = drop(session, 2);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(occupiedCells(session.current().state.board()).toSet(), {
        cells[0],
        cells[2],
      });
    });

    test('should_free_the_cell_when_the_move_that_took_it_is_undone', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(undoOf(session).undo());

      // Act
      final result = drop(session, 0);

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_refuse_undo_and_redo_when_session_is_paused', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(undoOf(session).undo());
      successOf(session.pause(t0));

      // Act
      final undo = undoOf(session).undo();
      final redo = redoOf(session).redo();

      // Assert
      expect(failureOf(undo), gamePaused);
      expect(failureOf(redo), gamePaused);
      expect(undoOf(session).canUndo(), isFalse);
      expect(redoOf(session).canRedo(), isFalse);
    });

    test('should_allow_undo_again_when_session_is_resumed', () {
      // Arrange
      final session = fitSession();
      successOf(drop(session, 0));
      successOf(session.pause(t0));
      successOf(session.resume(t0));

      // Act
      final result = undoOf(session).undo();

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_refuse_undo_and_redo_when_game_is_over', () {
      // Arrange
      final session = factoryWith(
        radius: 0,
        capabilities: fitLike(),
      ).createSession(42, t0);
      successOf(session.play(const DropPebble(HexCoord.origin), t0));

      // Act
      final undo = undoOf(session).undo();
      final redo = redoOf(session).redo();

      // Assert
      expect(failureOf(undo), gameFinished);
      expect(failureOf(redo), gameFinished);
      expect(undoOf(session).canUndo(), isFalse);
      expect(session.current().outcome, GameOutcome.victory);
    });
  });

  group('undo with a limit', () {
    test('should_reject_with_no_undos_left_when_limited_undo_is_spent', () {
      // Arrange
      final session = factoryWith(capabilities: mergeLike())
          .createSession(42, t0);
      successOf(drop(session, 0));
      successOf(drop(session, 1));
      successOf(drop(session, 2));
      successOf(undoOf(session).undo());

      // Act
      final can = undoOf(session).canUndo();
      final result = undoOf(session).undo();

      // Assert
      expect(can, isFalse);
      expect(failureOf(result), GameSession.noUndosLeft);
    });

    test('should_only_go_back_one_move_when_policy_keeps_one_move', () {
      // Arrange
      final session = factoryWith(capabilities: mergeLike())
          .createSession(42, t0);
      successOf(drop(session, 0));
      successOf(drop(session, 1));
      successOf(drop(session, 2));

      // Act
      successOf(undoOf(session).undo());

      // Assert
      expect(occupiedCells(session.current().state.board()).toSet(), {
        cells[0],
        cells[1],
      });
      expect(session.current().score, const Score(3));
    });

    test('should_answer_nothing_to_undo_when_older_moves_were_forgotten', () {
      // Arrange
      final session = factoryWith(capabilities: mergeLike(uses: 3))
          .createSession(42, t0);
      successOf(drop(session, 0));
      successOf(drop(session, 1));
      successOf(undoOf(session).undo());

      // Act
      final result = undoOf(session).undo();

      // Assert
      expect(failureOf(result), GameSession.nothingToUndo);
      expect(occupiedCount(session), 1);
    });

    test('should_not_give_the_undo_back_when_a_move_follows_the_undo', () {
      // Arrange
      final session = factoryWith(capabilities: mergeLike())
          .createSession(42, t0);
      successOf(drop(session, 0));
      successOf(drop(session, 1));
      successOf(undoOf(session).undo());
      successOf(drop(session, 2));

      // Act
      final result = undoOf(session).undo();

      // Assert
      expect(failureOf(result), GameSession.noUndosLeft);
      expect(occupiedCount(session), 2);
    });

    test('should_allow_every_use_when_policy_allows_several_uses', () {
      // Arrange
      final session = factoryWith(capabilities: mergeLike(uses: 2))
          .createSession(42, t0);
      successOf(drop(session, 0));
      successOf(undoOf(session).undo());
      successOf(drop(session, 1));

      // Act
      final second = undoOf(session).undo();
      successOf(drop(session, 2));
      final third = undoOf(session).undo();

      // Assert
      expect(second.isSuccess, isTrue);
      expect(failureOf(third), GameSession.noUndosLeft);
    });

    test('should_offer_no_redo_when_variant_has_only_undo', () {
      // Arrange
      final session = factoryWith(capabilities: mergeLike())
          .createSession(42, t0);
      successOf(drop(session, 0));

      // Act
      successOf(undoOf(session).undo());

      // Assert
      expect(session.redoable().isPresent, isFalse);
    });
  });

  group('continue game', () {
    /// A radius 2 game with random pieces, after its first 12 cells are filled.
    PebbleSession playTwelveMoves(int seed) {
      final session = factoryWith(
        radius: 2,
        fixedPieces: false,
      ).createSession(seed, t0);
      for (final at in HexagonShape(2).cells.take(12)) {
        successOf(session.play(DropPebble(at), t0));
      }
      return session;
    }

    GameSnapshot<PebbleState> snapshotAfter(
      PebbleFactory factory, {
      int moves = 2,
      int undos = 0,
      GameOutcome outcome = GameOutcome.inProgress,
    }) {
      final session = factory.createSession(42, t0);
      for (var i = 0; i < moves; i++) {
        successOf(drop(session, i));
      }
      final current = session.current();
      return GameSnapshot(
        state: current.state,
        score: current.score,
        outcome: outcome,
        moves: current.moves,
        undos: undos,
      );
    }

    test('should_start_paused_when_restored', () {
      // Arrange
      final factory = factoryWith();
      final snapshot = snapshotAfter(factory);

      // Act
      final session = factory.restoreSession(42, snapshot, Duration.zero);

      // Assert
      expect(session.isPaused(), isTrue);
      expect(failureOf(drop(session, 2)), gamePaused);
    });

    test('should_accept_moves_when_restored_game_is_resumed', () {
      // Arrange
      final factory = factoryWith();
      final session = factory.restoreSession(
        42,
        snapshotAfter(factory),
        Duration.zero,
      );
      successOf(session.resume(t0));

      // Act
      final result = drop(session, 2);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(session.current().moves, 3);
    });

    test('should_continue_from_the_snapshot_when_restored', () {
      // Arrange
      final factory = factoryWith();
      final snapshot = snapshotAfter(factory);

      // Act
      final session = factory.restoreSession(42, snapshot, Duration.zero);

      // Assert
      expect(session.current(), same(snapshot));
      expect(session.current().score, const Score(3));
      expect(session.result().isPresent, isFalse);
    });

    test('should_offer_nothing_to_undo_when_restored', () {
      // Arrange
      final factory = factoryWith(capabilities: fitLike());
      final session = factory.restoreSession(
        42,
        snapshotAfter(factory),
        Duration.zero,
      );
      successOf(session.resume(t0));

      // Act
      final can = undoOf(session).canUndo();
      final result = undoOf(session).undo();

      // Assert
      expect(can, isFalse);
      expect(failureOf(result), GameSession.nothingToUndo);
    });

    test('should_not_give_the_undos_back_when_restored_after_using_them', () {
      // Arrange
      final factory = factoryWith(capabilities: mergeLike());
      final session = factory.restoreSession(
        42,
        snapshotAfter(factory, undos: 1),
        Duration.zero,
      );
      successOf(session.resume(t0));
      successOf(drop(session, 2));

      // Act
      final result = undoOf(session).undo();

      // Assert
      expect(failureOf(result), GameSession.noUndosLeft);
    });

    test('should_continue_the_clock_from_the_played_time_when_restored', () {
      // Arrange
      final factory = factoryWith(capabilities: fitLike());
      final session = factory.restoreSession(
        42,
        snapshotAfter(factory),
        const Duration(seconds: 40),
      );
      final whilePaused = timerOf(session)
          .elapsed(t0.add(const Duration(hours: 1)));
      final resumedAt = t0.add(const Duration(hours: 1));
      successOf(session.resume(resumedAt));

      // Act
      final elapsed = timerOf(session)
          .elapsed(resumedAt.add(const Duration(seconds: 5)));

      // Assert
      expect(whilePaused, const Duration(seconds: 40));
      expect(elapsed, const Duration(seconds: 45));
    });

    test('should_throw_argument_error_when_restoring_a_game_that_is_over', () {
      // Arrange
      final factory = factoryWith();
      final over = snapshotAfter(factory, outcome: GameOutcome.victory);

      // Act
      void act() => factory.restoreSession(42, over, Duration.zero);

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_start_with_the_given_seed_when_nothing_was_drawn', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);

      // Act
      final seed = session.seedToContinue();

      // Assert
      expect(seed, 42);
    });

    test(
      'should_change_the_seed_to_continue_when_random_numbers_are_drawn',
      () {
        // Arrange
        final factory = factoryWith(fixedPieces: false);
        final session = factory.createSession(42, t0);

        // Act
        successOf(drop(session, 0));

        // Assert
        expect(session.seedToContinue(), isNot(42));
      },
    );

    test('should_keep_the_seed_to_continue_when_no_random_number_is_drawn', () {
      // Arrange
      final factory = factoryWith(fixedPieces: true);
      final session = factory.createSession(42, t0);

      // Act
      successOf(drop(session, 0));

      // Assert
      expect(session.seedToContinue(), 42);
    });

    test(
      'should_draw_same_next_pieces_when_restored_from_seed_to_continue',
      () {
        // Arrange
        final board = HexagonShape(2).cells.toList();
        final original = factoryWith(
          radius: 2,
          fixedPieces: false,
        ).createSession(42, t0);
        for (final at in board.take(3)) {
          successOf(original.play(DropPebble(at), t0));
        }
        final savedSnapshot = original.current();
        final savedSeed = original.seedToContinue();
        for (final at in board.skip(3).take(8)) {
          successOf(original.play(DropPebble(at), t0));
        }

        final restored = factoryWith(
          radius: 2,
          fixedPieces: false,
        ).restoreSession(savedSeed, savedSnapshot, Duration.zero);
        successOf(restored.resume(t0));

        // Act
        for (final at in board.skip(3).take(8)) {
          successOf(restored.play(DropPebble(at), t0));
        }

        // Assert
        expect(
          contentsOf(restored.current().state.board()),
          contentsOf(original.current().state.board()),
        );
        expect(restored.current().score, original.current().score);
      },
    );

    test('should_continue_the_same_random_numbers_when_restored_from_seed_to_continue', () {
      // Arrange
      final firstFactory = factoryWith(fixedPieces: false);
      final first = firstFactory.createSession(7, t0);
      successOf(drop(first, 0));
      successOf(drop(first, 1));
      final secondFactory = factoryWith(fixedPieces: false);
      secondFactory.restoreSession(
        first.seedToContinue(),
        first.current(),
        Duration.zero,
      );

      // Act
      final firstNumbers = [
        for (var i = 0; i < 5; i++) firstFactory.lastRandom!.nextInt(1000),
      ];
      final secondNumbers = [
        for (var i = 0; i < 5; i++) secondFactory.lastRandom!.nextInt(1000),
      ];

      // Assert
      expect(secondNumbers, firstNumbers);
    });

    test('should_play_the_same_game_when_the_seed_is_the_same', () {
      // Arrange
      const seed = 42;

      // Act
      final first = playTwelveMoves(seed);
      final second = playTwelveMoves(seed);

      // Assert
      expect(
        contentsOf(first.current().state.board()),
        contentsOf(second.current().state.board()),
      );
    });

    test('should_play_another_game_when_the_seed_is_different', () {
      // Arrange
      const firstSeed = 42;
      const secondSeed = 43;

      // Act
      final first = playTwelveMoves(firstSeed);
      final second = playTwelveMoves(secondSeed);

      // Assert
      expect(
        contentsOf(first.current().state.board()),
        isNot(contentsOf(second.current().state.board())),
      );
    });

    test('should_give_each_session_its_own_generator_when_two_are_created', () {
      // Arrange
      final factory = factoryWith(fixedPieces: false);
      final first = factory.createSession(42, t0);
      successOf(drop(first, 0));
      successOf(drop(first, 1));

      // Act
      final second = factory.createSession(42, t0);

      // Assert
      expect(second.seedToContinue(), 42);
      expect(first.seedToContinue(), isNot(42));
    });

    test('should_report_the_level_when_the_variant_has_levels', () {
      // Arrange
      final session = factoryWith(level: const Optional.of(LevelId('pebble-3')))
          .createSession(42, t0);

      // Act
      final level = session.levelId();

      // Assert
      expect(level, const Optional.of(LevelId('pebble-3')));
    });

    test('should_report_no_level_when_the_variant_is_endless', () {
      // Arrange
      final session = factoryWith().createSession(42, t0);

      // Act
      final level = session.levelId();

      // Assert
      expect(level, const Optional<LevelId>.empty());
    });
  });
}
