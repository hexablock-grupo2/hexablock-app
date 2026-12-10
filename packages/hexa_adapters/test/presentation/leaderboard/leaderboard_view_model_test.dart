import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../../support/fake_game.dart';
import '../../support/fake_variant.dart';
import '../../support/result_reading.dart';
import '../../support/scripted_command.dart';

const _entries = [
  LeaderboardEntry(rank: 1, player: 'ana', score: 3),
  LeaderboardEntry(rank: 2, player: 'leo', score: 2),
];

ScriptedCommand<GetLeaderboard, List<LeaderboardEntry>> _board([
  List<LeaderboardEntry> entries = _entries,
]) => ScriptedCommand.answering(Success(entries));

ScriptedCommand<GetLevelSelection, List<LevelSlot>> _noLevels() =>
    ScriptedCommand.answering(const Success([]));

LeaderboardViewModel _viewModel(
  IQueryService<GetLeaderboard, List<LeaderboardEntry>> board,
  List<IPlayableVariant> variants, {
  ScriptedCommand<GetLevelSelection, List<LevelSlot>>? levels,
}) => LeaderboardViewModel(
  leaderboard: board,
  levels: levels ?? _noLevels(),
  catalog: catalogOf(variants),
);

void main() {
  group('LeaderboardViewModel load', () {
    test('should_report_stars_unit_when_fit_leaderboard', () async {
      // Arrange
      final viewModel = _viewModel(_board(), [
        FakeVariant('fit', hasLevels: true, unit: LeaderboardUnit.stars),
      ]);

      // Act
      final rows = valueOf(
        await viewModel.load(
          const GameId('fit'),
          const Optional.of(LevelId('fit-01')),
        ),
      );

      // Assert
      expect(rows.map((row) => row.unit), everyElement(LeaderboardUnit.stars));
      expect(rows.map((row) => row.value), [3, 2]);
      expect(viewModel.state.unit, LeaderboardUnit.stars);
    });

    test('should_report_points_unit_when_endless_leaderboard', () async {
      // Arrange
      final viewModel = _viewModel(_board(), [FakeVariant('lines')]);

      // Act
      final rows = valueOf(
        await viewModel.load(const GameId('lines'), const Optional.empty()),
      );

      // Assert
      expect(rows.map((row) => row.unit), everyElement(LeaderboardUnit.points));
    });

    test('should_map_rank_player_and_value_when_entries_load', () async {
      // Arrange
      final viewModel = _viewModel(_board(), [FakeVariant('lines')]);

      // Act
      final rows = valueOf(
        await viewModel.load(const GameId('lines'), const Optional.empty()),
      );

      // Assert
      expect(rows.first.rank, 1);
      expect(rows.first.player, 'ana');
      expect(rows.last.rank, 2);
      expect(rows.last.player, 'leo');
      expect(viewModel.state.rows, rows);
    });

    test('should_ask_for_the_game_and_level_when_loading', () async {
      // Arrange
      final board = _board();
      final viewModel = _viewModel(board, [FakeVariant('sort')]);

      // Act
      await viewModel.load(
        const GameId('sort'),
        const Optional.of(LevelId('sort-02')),
      );

      // Assert
      final query = board.requests.single;
      expect(query.gameId, const GameId('sort'));
      expect(query.level, const Optional.of(LevelId('sort-02')));
      expect(query.limit, LeaderboardViewModel.defaultLimit);
    });

    test('should_keep_limit_between_1_and_100_when_it_is_outside', () async {
      // Arrange
      final board = _board();
      final viewModel = _viewModel(board, [FakeVariant('lines')]);

      // Act
      await viewModel.load(
        const GameId('lines'),
        const Optional.empty(),
        limit: 0,
      );
      await viewModel.load(
        const GameId('lines'),
        const Optional.empty(),
        limit: 500,
      );
      await viewModel.load(
        const GameId('lines'),
        const Optional.empty(),
        limit: 50,
      );

      // Assert
      expect(board.requests.map((query) => query.limit), [1, 100, 50]);
    });

    test(
      'should_fail_with_unknown_game_when_game_is_not_in_the_catalog',
      () async {
        // Arrange
        final board = _board();
        final viewModel = _viewModel(board, [FakeVariant('lines')]);

        // Act
        final result = await viewModel.load(
          const GameId('nope'),
          const Optional.empty(),
        );

        // Assert
        expect(errorOf(result), PresentationErrors.unknownGame);
        expect(board.calls, 0);
      },
    );

    test('should_keep_previous_rows_and_fail_when_board_cannot_load', () async {
      // Arrange
      final board = ScriptedCommand<GetLeaderboard, List<LeaderboardEntry>>([
        const Success<List<LeaderboardEntry>, AppError>(_entries),
        const Failure<List<LeaderboardEntry>, AppError>(
          AdapterErrors.networkUnavailable,
        ),
      ]);
      final viewModel = _viewModel(board, [FakeVariant('lines')]);
      await viewModel.load(const GameId('lines'), const Optional.empty());

      // Act
      final result = await viewModel.load(
        const GameId('lines'),
        const Optional.empty(),
      );

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
      expect(viewModel.state.rows, hasLength(2));
    });

    test('should_keep_newest_board_when_older_answer_arrives_last', () async {
      // Arrange
      final board = OutOfOrderQuery<GetLeaderboard, List<LeaderboardEntry>>();
      final viewModel = _viewModel(board, [
        FakeVariant('lines'),
        FakeVariant('fit', unit: LeaderboardUnit.stars),
      ]);
      final older = viewModel.load(
        const GameId('lines'),
        const Optional.empty(),
      );
      final newer = viewModel.load(const GameId('fit'), const Optional.empty());
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      // Act
      board.answer(
        1,
        const Success([LeaderboardEntry(rank: 1, player: 'leo', score: 3)]),
      );
      await newer;
      board.answer(0, const Success(_entries));
      await older;

      // Assert
      expect(viewModel.state.unit, LeaderboardUnit.stars);
      expect(viewModel.state.rows.single.player, 'leo');
      expect(notifications, 1);
    });

    test('should_show_no_rows_when_board_is_empty', () async {
      // Arrange
      final viewModel = _viewModel(_board([]), [FakeVariant('lines')]);

      // Act
      final rows = valueOf(
        await viewModel.load(const GameId('lines'), const Optional.empty()),
      );

      // Assert
      expect(rows, isEmpty);
    });

    test('should_notify_listeners_when_board_loads', () async {
      // Arrange
      final viewModel = _viewModel(_board(), [FakeVariant('lines')]);
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      // Act
      await viewModel.load(const GameId('lines'), const Optional.empty());

      // Assert
      expect(notifications, 1);
    });
  });

  group('LeaderboardViewModel levels', () {
    test('should_list_levels_of_the_game_when_asked', () async {
      // Arrange
      final levels =
          ScriptedCommand<GetLevelSelection, List<LevelSlot>>.answering(
            const Success([
              LevelSlot(
                levelId: LevelId('fit-01'),
                order: 1,
                unlocked: true,
                completed: true,
                stars: 2,
              ),
            ]),
          );
      final viewModel = _viewModel(_board(), [
        FakeVariant('fit'),
      ], levels: levels);

      // Act
      final slots = valueOf(await viewModel.levels(const GameId('fit')));

      // Assert
      expect(levels.requests.single.gameId, const GameId('fit'));
      expect(slots.single.levelId, const LevelId('fit-01'));
      expect(slots.single.stars, 2);
    });

    test('should_fail_when_levels_cannot_load', () async {
      // Arrange
      final viewModel = _viewModel(
        _board(),
        [FakeVariant('fit')],
        levels: ScriptedCommand.answering(
          const Failure(AdapterErrors.unreadableData),
        ),
      );

      // Act
      final result = await viewModel.levels(const GameId('fit'));

      // Assert
      expect(errorOf(result), AdapterErrors.unreadableData);
    });
  });
}
