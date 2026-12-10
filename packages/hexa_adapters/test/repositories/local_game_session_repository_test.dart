import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/in_memory_key_value_store.dart';
import '../support/test_clocks.dart';
import '../support/variant_fixtures.dart';

final DateTime _start = DateTime.utc(2026, 12, 10, 12);
const Duration _playedBeforeSaving = Duration(seconds: 30);

void main() {
  _suiteFor(linesFixture());
  _suiteFor(mergeFixture());
  _suiteFor(sortFixture());
  _suiteFor(fitFixture());

  group('LocalGameSessionRepository', () {
    test('should_keep_one_saved_game_per_game_id', () async {
      // Arrange
      final store = InMemoryKeyValueStore();
      final lines = linesFixture();
      final merge = mergeFixture();
      final linesRepository = _repositoryOf(lines, store, FixedClock(_start));
      final mergeRepository = _repositoryOf(merge, store, FixedClock(_start));
      final linesGame = lines.newGame(1, _start);
      final mergeGame = merge.newGame(2, _start);
      lines.play(linesGame, 3, _start);
      merge.play(mergeGame, 2, _start);
      expect((await linesRepository.save(linesGame)).isSuccess, isTrue);
      expect((await mergeRepository.save(mergeGame)).isSuccess, isTrue);

      // Act
      final linesAfter = await _repositoryOf(
        lines,
        store,
        FixedClock(_start),
      ).findActive();
      final mergeAfter = await _repositoryOf(
        merge,
        store,
        FixedClock(_start),
      ).findActive();

      // Assert
      expect(_sessionOf(linesAfter).current().moves, 3);
      expect(_sessionOf(mergeAfter).current().moves, 2);
    });

    test('should_replace_the_saved_game_when_a_newer_one_is_saved', () async {
      // Arrange
      final store = InMemoryKeyValueStore();
      final fixture = linesFixture();
      final repository = _repositoryOf(fixture, store, FixedClock(_start));
      final game = fixture.newGame(1, _start);
      fixture.play(game, 1, _start);
      expect((await repository.save(game)).isSuccess, isTrue);
      fixture.play(game, 2, _start);
      expect((await repository.save(game)).isSuccess, isTrue);

      // Act
      final restored = await _repositoryOf(
        fixture,
        store,
        FixedClock(_start),
      ).findActive();

      // Assert
      expect(_sessionOf(restored).current().moves, 3);
      expect(store.texts, hasLength(1));
    });
  });
}

/// The tests every variant must pass: save a game, close the app, open it
/// again, and the game goes on as if it had never been closed.
void _suiteFor<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
>(VariantFixture<TCell, TMove, TState, TPiece> fixture) {
  group('LocalGameSessionRepository with ${fixture.name}', () {
    late InMemoryKeyValueStore store;
    late FixedClock clock;

    setUp(() {
      store = InMemoryKeyValueStore();
      clock = FixedClock(_start);
    });

    Future<GameSession<TCell, TMove, TState>> savedAfter(
      int seed,
      int moves,
    ) async {
      final game = fixture.newGame(seed, _start);
      fixture.play(game, moves, _start);
      clock.current = _start.add(_playedBeforeSaving);
      final saved = await _repositoryOf(fixture, store, clock).save(game);
      expect(saved.isSuccess, isTrue);
      return game;
    }

    test(
      'should_continue_exactly_like_an_unclosed_game_when_saved_and_restored',
      () async {
        // Arrange
        final unclosed = await savedAfter(42, 5);
        final restored = _sessionOf(
          await _repositoryOf(fixture, store, clock).findActive(),
        );
        final resumedAt = clock.now();
        expect(restored.resume(resumedAt).isSuccess, isTrue);
        final moves = fixture.play(unclosed, 6, resumedAt);

        // Act
        final accepted = fixture.replay(restored, moves, resumedAt);

        // Assert
        expect(moves, isNotEmpty);
        expect(accepted, isTrue);
        expect(
          jsonEncode(fixture.serializer.toJson(restored.current().state)),
          jsonEncode(fixture.serializer.toJson(unclosed.current().state)),
        );
        expect(restored.current().score, unclosed.current().score);
        expect(restored.current().moves, unclosed.current().moves);
        expect(restored.current().undos, unclosed.current().undos);
        expect(restored.current().outcome, unclosed.current().outcome);
        expect(restored.seedToContinue(), unclosed.seedToContinue());
      },
    );

    test(
      'should_restore_the_game_paused_when_it_is_read_after_a_restart',
      () async {
        // Arrange
        await savedAfter(42, 3);

        // Act
        final restored = _sessionOf(
          await _repositoryOf(fixture, store, clock).findActive(),
        );

        // Assert
        expect(restored.isPaused(), isTrue);
        expect(restored.result().isPresent, isFalse);
      },
    );

    test('should_keep_the_game_level_when_it_is_restored', () async {
      // Arrange
      final unclosed = await savedAfter(42, 2);

      // Act
      final restored = _sessionOf(
        await _repositoryOf(fixture, store, clock).findActive(),
      );

      // Assert
      expect(restored.levelId(), unclosed.levelId());
    });

    test(
      'should_keep_the_same_next_random_numbers_when_it_is_restored',
      () async {
        // Arrange
        final unclosed = await savedAfter(2026, 4);

        // Act
        final restored = _sessionOf(
          await _repositoryOf(fixture, store, clock).findActive(),
        );

        // Assert
        expect(restored.seedToContinue(), unclosed.seedToContinue());
      },
    );

    test('should_answer_empty_when_nothing_is_saved', () async {
      // Arrange
      final repository = _repositoryOf(fixture, store, clock);

      // Act
      final found = await repository.findActive();

      // Assert
      expect(valueOf(found).isPresent, isFalse);
    });

    test('should_answer_the_game_in_memory_when_it_is_found_again', () async {
      // Arrange
      final repository = _repositoryOf(fixture, store, clock);
      final game = fixture.newGame(42, _start);
      expect((await repository.save(game)).isSuccess, isTrue);

      // Act
      final found = await repository.findActive();

      // Assert
      expect(_sessionOf(found), same(game));
    });

    test('should_delete_saved_game_when_deleted', () async {
      // Arrange
      await savedAfter(42, 2);
      final repository = _repositoryOf(fixture, store, clock);
      expect((await repository.delete()).isSuccess, isTrue);

      // Act
      final found = await _repositoryOf(fixture, store, clock).findActive();

      // Assert
      expect(valueOf(found).isPresent, isFalse);
      expect(store.texts, isEmpty);
    });

    test('should_forget_the_game_in_memory_when_deleted', () async {
      // Arrange
      final repository = _repositoryOf(fixture, store, clock);
      expect(
        (await repository.save(fixture.newGame(42, _start))).isSuccess,
        isTrue,
      );
      expect((await repository.delete()).isSuccess, isTrue);

      // Act
      final found = await repository.findActive();

      // Assert
      expect(valueOf(found).isPresent, isFalse);
    });

    test('should_succeed_when_deleting_and_nothing_is_saved', () async {
      // Arrange
      final repository = _repositoryOf(fixture, store, clock);

      // Act
      final deleted = await repository.delete();

      // Assert
      expect(deleted.isSuccess, isTrue);
    });

    test(
      'should_fail_with_storage_unavailable_when_device_cannot_write',
      () async {
        // Arrange
        store.failWrites = true;
        final repository = _repositoryOf(fixture, store, clock);

        // Act
        final saved = await repository.save(fixture.newGame(42, _start));

        // Assert
        expect(errorOf(saved), const AppError.storageUnavailable());
        expect(store.texts, isEmpty);
      },
    );

    test('should_keep_the_previous_game_when_a_write_fails', () async {
      // Arrange
      final repository = _repositoryOf(fixture, store, clock);
      final previous = fixture.newGame(42, _start);
      expect((await repository.save(previous)).isSuccess, isTrue);
      store.failWrites = true;
      final newer = fixture.newGame(7, _start);
      expect((await repository.save(newer)).isSuccess, isFalse);

      // Act
      final found = await repository.findActive();

      // Assert
      expect(_sessionOf(found), same(previous));
    });

    test('should_keep_the_saved_game_when_a_delete_fails', () async {
      // Arrange
      final repository = _repositoryOf(fixture, store, clock);
      expect(
        (await repository.save(fixture.newGame(42, _start))).isSuccess,
        isTrue,
      );
      store.failWrites = true;

      // Act
      final deleted = await repository.delete();

      // Assert
      expect(errorOf(deleted), const AppError.storageUnavailable());
      expect(valueOf(await repository.findActive()).isPresent, isTrue);
    });

    test(
      'should_fail_with_unreadable_data_when_saved_text_is_corrupt',
      () async {
        // Arrange
        await savedAfter(42, 3);
        store.corruptAll('{"this is": not json');

        // Act
        final found = await _repositoryOf(fixture, store, clock).findActive();

        // Assert
        expectUnreadable(found);
      },
    );

    test(
      'should_fail_with_unreadable_data_when_saved_text_is_not_an_object',
      () async {
        // Arrange
        await savedAfter(42, 3);
        store.corruptAll('[1, 2, 3]');

        // Act
        final found = await _repositoryOf(fixture, store, clock).findActive();

        // Assert
        expectUnreadable(found);
      },
    );

    test('should_fail_with_unreadable_data_when_a_field_is_missing', () async {
      // Arrange
      await savedAfter(42, 3);
      store.corruptAll('{"gameId": "${fixture.gameId.value}"}');

      // Act
      final found = await _repositoryOf(fixture, store, clock).findActive();

      // Assert
      expectUnreadable(found);
    });

    test(
      'should_fail_with_unreadable_data_when_the_saved_state_is_broken',
      () async {
        // Arrange
        await savedAfter(42, 3);
        final saved = jsonDecode(store.texts.values.single) as JsonMap;
        saved['state'] = <String, dynamic>{'board': 'nothing'};
        store.corruptAll(jsonEncode(saved));

        // Act
        final found = await _repositoryOf(fixture, store, clock).findActive();

        // Assert
        expectUnreadable(found);
      },
    );

    test('should_fail_with_unreadable_data_when_device_cannot_read', () async {
      // Arrange
      await savedAfter(42, 3);
      store.failReads = true;

      // Act
      final found = await _repositoryOf(fixture, store, clock).findActive();

      // Assert
      expectUnreadable(found);
    });

    test(
      'should_fail_with_the_provider_error_when_the_level_cannot_be_built',
      () async {
        // Arrange
        await savedAfter(42, 3);
        const missing = AppError('level-not-found', 'No such level.');
        final provider = FixedFactoryProvider(fixture.factory)
          ..failure = missing;
        final repository = LocalGameSessionRepository(
          store: store,
          gameId: fixture.gameId,
          serializer: fixture.serializer,
          factories: provider,
          clock: clock,
        );

        // Act
        final found = await repository.findActive();

        // Assert
        expect(errorOf(found), missing);
      },
    );

    test(
      'should_start_a_new_game_when_the_corrupt_one_is_saved_over',
      () async {
        // Arrange
        await savedAfter(42, 3);
        store.corruptAll('garbage');
        final repository = _repositoryOf(fixture, store, clock);
        expect(
          (await repository.save(fixture.newGame(9, _start))).isSuccess,
          isTrue,
        );

        // Act
        final found = await _repositoryOf(fixture, store, clock).findActive();

        // Assert
        expect(_sessionOf(found).current().moves, 0);
      },
    );

    if (fixture.hasUndo) {
      test('should_keep_used_undos_when_restored', () async {
        // Arrange
        final game = fixture.newGame(42, _start);
        fixture.play(game, 2, _start);
        final undo = switch (game.undoable()) {
          Present(:final value) => value,
          Empty() => throw StateError('${fixture.name} should have undo.'),
        };
        expect(undo.undo().isSuccess, isTrue);
        expect(
          (await _repositoryOf(fixture, store, clock).save(game)).isSuccess,
          isTrue,
        );

        // Act
        final restored = _sessionOf(
          await _repositoryOf(fixture, store, clock).findActive(),
        );

        // Assert
        expect(game.current().undos, 1);
        expect(restored.current().undos, 1);
      });
    }

    if (fixture.factory.capabilities().timed) {
      test(
        'should_keep_the_played_time_when_a_timed_game_is_restored',
        () async {
          // Arrange
          await savedAfter(42, 3);

          // Act
          final restored = _sessionOf(
            await _repositoryOf(fixture, store, clock).findActive(),
          );

          // Assert
          final timer = switch (restored.timed()) {
            Present(:final value) => value,
            Empty() => throw StateError('Expected a stopwatch.'),
          };
          expect(timer.elapsed(clock.now()), _playedBeforeSaving);
        },
      );
    }
  });
}

LocalGameSessionRepository<TCell, TMove, TState, TPiece> _repositoryOf<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
>(
  VariantFixture<TCell, TMove, TState, TPiece> fixture,
  InMemoryKeyValueStore store,
  FixedClock clock,
) => LocalGameSessionRepository(
  store: store,
  gameId: fixture.gameId,
  serializer: fixture.serializer,
  factories: FixedFactoryProvider(fixture.factory),
  clock: clock,
);

GameSession<TCell, TMove, TState>
_sessionOf<TCell extends Object, TMove, TState extends IGameState<TCell>>(
  Result<Optional<GameSession<TCell, TMove, TState>>, AppError> found,
) => switch (valueOf(found)) {
  Present(:final value) => value,
  Empty() => throw StateError('Expected a saved game.'),
};
