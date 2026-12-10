import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../../support/fake_variant.dart';
import '../../support/scripted_command.dart';

ScriptedCommand<T, void> _syncOk<T>() =>
    ScriptedCommand<T, void>.answering(const Success(null));

HomeViewModel _home(
  List<IPlayableVariant> variants, {
  ScriptedCommand<SyncProgress, void>? progress,
  ScriptedCommand<SyncLeaderboard, void>? leaderboard,
}) => HomeViewModel(
  catalog: catalogOf(variants),
  syncProgress: progress ?? _syncOk(),
  syncLeaderboard: leaderboard ?? _syncOk(),
);

void main() {
  group('HomeViewModel cards', () {
    test('should_offer_new_game_when_saved_game_is_unreadable', () async {
      // Arrange
      final home = _home([
        FakeVariant('a', saved: const Failure(AdapterErrors.unreadableData)),
      ]);

      // Act
      final result = await home.open();

      // Assert
      final card = home.state.cards.single;
      expect(result.isSuccess, isTrue);
      expect(card.offersStartNew, isTrue);
      expect(card.canContinue, isFalse);
      expect(card.savedGame, SavedGameStatus.unreadable);
    });

    test('should_offer_continue_when_a_game_is_saved', () async {
      // Arrange
      final home = _home([FakeVariant('a', saved: const Success(true))]);

      // Act
      await home.open();

      // Assert
      final card = home.state.cards.single;
      expect(card.canContinue, isTrue);
      expect(card.offersStartNew, isFalse);
    });

    test('should_offer_neither_when_no_game_is_saved', () async {
      // Arrange
      final home = _home([FakeVariant('a')]);

      // Act
      await home.open();

      // Assert
      final card = home.state.cards.single;
      expect(card.canContinue, isFalse);
      expect(card.offersStartNew, isFalse);
    });

    test(
      'should_offer_neither_when_saved_game_check_fails_otherwise',
      () async {
        // Arrange
        final home = _home([
          FakeVariant('a', saved: const Failure(AppError.storageUnavailable())),
        ]);

        // Act
        await home.open();

        // Assert
        expect(home.state.cards.single.savedGame, SavedGameStatus.none);
      },
    );

    test(
      'should_list_one_card_per_variant_in_catalog_order_when_opened',
      () async {
        // Arrange
        final home = _home([
          FakeVariant('b', hasLevels: true),
          FakeVariant('a', saved: const Success(true)),
        ]);

        // Act
        await home.open();

        // Assert
        final cards = home.state.cards;
        expect(cards.map((card) => card.gameId.value), ['b', 'a']);
        expect(cards.map((card) => card.hasLevels), [true, false]);
      },
    );

    test('should_return_the_catalog_variants_when_games_is_asked', () {
      // Arrange
      final home = _home([FakeVariant('a'), FakeVariant('b')]);

      // Act
      final games = home.games();

      // Assert
      expect(games.map((game) => game.descriptor().gameId.value), ['a', 'b']);
    });
  });

  group('HomeViewModel sync', () {
    test('should_sync_progress_and_leaderboard_when_opened', () async {
      // Arrange
      final progress = _syncOk<SyncProgress>();
      final leaderboard = _syncOk<SyncLeaderboard>();
      final home = _home(
        [FakeVariant('a')],
        progress: progress,
        leaderboard: leaderboard,
      );

      // Act
      await home.open();

      // Assert
      expect(progress.calls, 1);
      expect(leaderboard.calls, 1);
    });

    test('should_succeed_and_keep_cards_when_sync_fails', () async {
      // Arrange
      const offline = AppError('unauthenticated', 'No account.');
      final home = _home(
        [FakeVariant('a', saved: const Success(true))],
        progress: ScriptedCommand<SyncProgress, void>.answering(
          const Failure(offline),
        ),
        leaderboard: ScriptedCommand<SyncLeaderboard, void>.answering(
          const Failure(offline),
        ),
      );

      // Act
      final result = await home.open();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(home.state.syncing, isFalse);
      expect(home.state.cards.single.canContinue, isTrue);
    });

    test('should_show_syncing_then_done_when_opened', () async {
      // Arrange
      final home = _home([FakeVariant('a')]);
      final seen = <bool>[];
      home.addListener(() => seen.add(home.state.syncing));

      // Act
      await home.open();

      // Assert
      expect(seen, [true, false]);
    });

    test('should_stop_syncing_when_a_sync_throws', () async {
      // Arrange
      final home = _home(
        [FakeVariant('a')],
        progress: ScriptedCommand<SyncProgress, void>.throwing(
          StateError('boom'),
        ),
      );

      // Act
      final open = home.open();

      // Assert
      await expectLater(open, throwsStateError);
      expect(home.state.syncing, isFalse);
    });

    test('should_not_fail_when_catalog_is_empty', () async {
      // Arrange
      final home = _home([]);

      // Act
      final result = await home.open();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(home.state.cards, isEmpty);
    });
  });
}
