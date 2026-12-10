import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../../support/fake_variant.dart';
import '../../support/result_reading.dart';
import '../../support/scripted_command.dart';

const _game = GameId('g');

GameResult _result({
  Optional<LevelId> level = const Optional.of(LevelId('lvl-1')),
  GameOutcome outcome = GameOutcome.victory,
  Optional<int> stars = const Optional.of(2),
}) => GameResult(
  gameId: _game,
  levelId: level,
  outcome: outcome,
  score: const Score(120),
  stars: stars,
);

LevelSlot _slot(int order, {bool unlocked = true}) => LevelSlot(
  levelId: LevelId('lvl-$order'),
  order: order,
  unlocked: unlocked,
  completed: false,
  stars: 0,
);

ScriptedCommand<GetLevelSelection, List<LevelSlot>> _levels(
  List<LevelSlot> slots,
) => ScriptedCommand.answering(Success(slots));

ResultViewModel _viewModel(
  RecordingGame game,
  GameResult result,
  ScriptedCommand<GetLevelSelection, List<LevelSlot>> levels, {
  ScriptedCommand<SyncLeaderboard, void>? publish,
}) => ResultViewModel(
  game: game,
  result: result,
  levels: levels,
  publish: publish == null ? const Optional.empty() : Optional.of(publish),
);

/// A server that never answers.
final class _SilentPublisher implements ICommandService<SyncLeaderboard, void> {
  @override
  Future<Result<void, AppError>> execute(SyncLeaderboard command) =>
      Completer<Result<void, AppError>>().future;
}

void main() {
  group('ResultViewModel open', () {
    test('should_describe_the_result_when_created', () {
      // Arrange
      final viewModel = _viewModel(RecordingGame(), _result(), _levels([]));

      // Act
      final view = viewModel.state;

      // Assert
      expect(view.gameId, _game);
      expect(view.victory, isTrue);
      expect(view.score, 120);
      expect(view.stars, const Optional.of(2));
      expect(view.levelId, const Optional.of(LevelId('lvl-1')));
      expect(view.hasNextLevel, isFalse);
    });

    test('should_report_defeat_when_game_was_lost', () {
      // Arrange
      final viewModel = _viewModel(
        RecordingGame(),
        _result(outcome: GameOutcome.defeat),
        _levels([]),
      );

      // Act
      final view = viewModel.state;

      // Assert
      expect(view.victory, isFalse);
    });

    test('should_have_next_level_when_following_level_is_open', () async {
      // Arrange
      final levels = _levels([_slot(2), _slot(1), _slot(3, unlocked: false)]);
      final viewModel = _viewModel(RecordingGame(), _result(), levels);

      // Act
      final view = valueOf(await viewModel.open());

      // Assert
      expect(view.hasNextLevel, isTrue);
      expect(viewModel.state.hasNextLevel, isTrue);
    });

    test('should_have_no_next_level_when_following_level_is_locked', () async {
      // Arrange
      final levels = _levels([_slot(1), _slot(2, unlocked: false)]);
      final viewModel = _viewModel(RecordingGame(), _result(), levels);

      // Act
      final view = valueOf(await viewModel.open());

      // Assert
      expect(view.hasNextLevel, isFalse);
    });

    test('should_have_no_next_level_when_it_was_the_last_level', () async {
      // Arrange
      final viewModel = _viewModel(
        RecordingGame(),
        _result(level: const Optional.of(LevelId('lvl-2'))),
        _levels([_slot(1), _slot(2)]),
      );

      // Act
      final view = valueOf(await viewModel.open());

      // Assert
      expect(view.hasNextLevel, isFalse);
    });

    test('should_not_ask_for_levels_when_game_is_endless', () async {
      // Arrange
      final levels = _levels([_slot(1)]);
      final viewModel = _viewModel(
        RecordingGame(),
        _result(level: const Optional.empty()),
        levels,
      );

      // Act
      final view = valueOf(await viewModel.open());

      // Assert
      expect(view.hasNextLevel, isFalse);
      expect(levels.calls, 0);
    });

    test(
      'should_fail_and_have_no_next_level_when_levels_cannot_load',
      () async {
        // Arrange
        final viewModel = _viewModel(
          RecordingGame(),
          _result(),
          ScriptedCommand.answering(
            const Failure(AdapterErrors.unreadableData),
          ),
        );

        // Act
        final result = await viewModel.open();

        // Assert
        expect(errorOf(result), AdapterErrors.unreadableData);
        expect(viewModel.state.hasNextLevel, isFalse);
      },
    );

    test('should_publish_result_when_a_publisher_is_given', () async {
      // Arrange
      final publish = ScriptedCommand<SyncLeaderboard, void>.answering(
        const Success(null),
      );
      final viewModel = _viewModel(
        RecordingGame(),
        _result(),
        _levels([_slot(1)]),
        publish: publish,
      );

      // Act
      await viewModel.open();

      // Assert
      expect(publish.calls, 1);
    });

    test('should_succeed_when_publishing_fails', () async {
      // Arrange
      final publish = ScriptedCommand<SyncLeaderboard, void>.answering(
        const Failure(AdapterErrors.networkUnavailable),
      );
      final viewModel = _viewModel(
        RecordingGame(),
        _result(),
        _levels([_slot(1), _slot(2)]),
        publish: publish,
      );

      // Act
      final result = await viewModel.open();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(viewModel.state.hasNextLevel, isTrue);
    });

    test('should_not_wait_when_the_publisher_never_answers', () async {
      // Arrange
      final viewModel = ResultViewModel(
        game: RecordingGame(),
        result: _result(),
        levels: _levels([_slot(1), _slot(2)]),
        publish: Optional.of(_SilentPublisher()),
      );

      // Act
      final result = await viewModel.open().timeout(const Duration(seconds: 1));

      // Assert
      expect(valueOf(result).hasNextLevel, isTrue);
    });

    test('should_notify_before_publishing_when_opened', () async {
      // Arrange
      final publish = ScriptedCommand<SyncLeaderboard, void>.answering(
        const Success(null),
      );
      final viewModel = _viewModel(
        RecordingGame(),
        _result(),
        _levels([_slot(1)]),
        publish: publish,
      );
      var callsWhenNotified = -1;
      viewModel.addListener(() => callsWhenNotified = publish.calls);

      // Act
      await viewModel.open();

      // Assert
      expect(callsWhenNotified, 0);
    });
  });

  group('ResultViewModel actions', () {
    test('should_start_next_open_level_when_next_level_is_chosen', () async {
      // Arrange
      final game = RecordingGame();
      final viewModel = _viewModel(
        game,
        _result(),
        _levels([_slot(1), _slot(2)]),
      );

      // Act
      final result = await viewModel.nextLevel();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(game.started, [const Optional.of(LevelId('lvl-2'))]);
    });

    test('should_fail_with_no_next_level_when_there_is_none', () async {
      // Arrange
      final game = RecordingGame();
      final viewModel = _viewModel(
        game,
        _result(),
        _levels([_slot(1), _slot(2, unlocked: false)]),
      );

      // Act
      final result = await viewModel.nextLevel();

      // Assert
      expect(errorOf(result), PresentationErrors.noNextLevel);
      expect(game.started, isEmpty);
    });

    test('should_fail_with_no_next_level_when_game_is_endless', () async {
      // Arrange
      final viewModel = _viewModel(
        RecordingGame(),
        _result(level: const Optional.empty()),
        _levels([_slot(1)]),
      );

      // Act
      final result = await viewModel.nextLevel();

      // Assert
      expect(errorOf(result), PresentationErrors.noNextLevel);
    });

    test(
      'should_answer_levels_error_when_next_level_cannot_be_found',
      () async {
        // Arrange
        final game = RecordingGame();
        final viewModel = _viewModel(
          game,
          _result(),
          ScriptedCommand.answering(
            const Failure(AdapterErrors.unreadableData),
          ),
        );

        // Act
        final result = await viewModel.nextLevel();

        // Assert
        expect(errorOf(result), AdapterErrors.unreadableData);
        expect(game.started, isEmpty);
      },
    );

    test('should_start_same_level_when_retrying', () async {
      // Arrange
      final game = RecordingGame();
      final viewModel = _viewModel(game, _result(), _levels([]));

      // Act
      await viewModel.retry();

      // Assert
      expect(game.started, [const Optional.of(LevelId('lvl-1'))]);
    });

    test('should_start_endless_game_when_retrying_without_level', () async {
      // Arrange
      final game = RecordingGame();
      final viewModel = _viewModel(
        game,
        _result(level: const Optional.empty()),
        _levels([]),
      );

      // Act
      await viewModel.retry();

      // Assert
      expect(game.started, [const Optional<LevelId>.empty()]);
    });
  });
}
