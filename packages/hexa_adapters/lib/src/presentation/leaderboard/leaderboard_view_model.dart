import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../../catalog/variant_catalog.dart';
import '../../catalog/variant_descriptor.dart';
import '../levels/level_slot_view.dart';
import '../observable_view_model.dart';
import '../views/value_equality.dart';

/// One row of a leaderboard. [value] is in [unit]: points or stars.
@immutable
final class LeaderboardRowView {
  const LeaderboardRowView({
    required this.rank,
    required this.player,
    required this.value,
    required this.unit,
  });

  /// Position, from 1.
  final int rank;

  final String player;
  final int value;
  final LeaderboardUnit unit;

  @override
  bool operator ==(Object other) =>
      other is LeaderboardRowView &&
      other.rank == rank &&
      other.player == player &&
      other.value == value &&
      other.unit == unit;

  @override
  int get hashCode => Object.hash(rank, player, value, unit);
}

/// What the leaderboard screen draws.
@immutable
final class LeaderboardState {
  const LeaderboardState({required this.rows, required this.unit});

  /// Nothing loaded yet.
  static const LeaderboardState empty = LeaderboardState(
    rows: [],
    unit: LeaderboardUnit.points,
  );

  /// The rows, best first. The list is not copied: whoever builds the state
  /// must not change it afterwards.
  final List<LeaderboardRowView> rows;

  /// What the values of the rows are counted in.
  final LeaderboardUnit unit;

  @override
  bool operator ==(Object other) =>
      other is LeaderboardState &&
      other.unit == unit &&
      sameElements(other.rows, rows);

  @override
  int get hashCode => Object.hash(unit, Object.hashAll(rows));
}

/// The leaderboard screen.
final class LeaderboardViewModel extends ObservableViewModel {
  LeaderboardViewModel({
    required this._leaderboard,
    required this._levels,
    required this._catalog,
  });

  /// The most rows the server answers for one request.
  static const int maxLimit = 100;

  /// How many rows are asked for when the screen does not say.
  static const int defaultLimit = 20;

  /// The error of a game that is not in the catalog.
  static const AppError unknownGame = AppError(
    'unknown-game',
    'The game is not registered.',
  );

  final IQueryService<GetLeaderboard, List<LeaderboardEntry>> _leaderboard;
  final IQueryService<GetLevelSelection, List<LevelSlot>> _levels;
  final VariantCatalog _catalog;

  LeaderboardState _state = LeaderboardState.empty;

  LeaderboardState get state => _state;

  /// Loads the best entries of [gameId], of [level] when it has levels. The
  /// unit of the values comes from the variant's data. [limit] is kept
  /// between 1 and [maxLimit], what the server accepts.
  Future<Result<List<LeaderboardRowView>, AppError>> load(
    GameId gameId,
    Optional<LevelId> level, {
    int limit = defaultLimit,
  }) async {
    final LeaderboardUnit unit;
    switch (_catalog.byId(gameId)) {
      case Empty():
        return const Failure(unknownGame);
      case Present(value: final variant):
        unit = variant.descriptor().leaderboardUnit;
    }
    final query = GetLeaderboard(
      gameId: gameId,
      level: level,
      limit: limit.clamp(1, maxLimit),
    );
    switch (await _leaderboard.execute(query)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final entries):
        // The entry's score is the board's value: stars on a stars board.
        final rows = List<LeaderboardRowView>.unmodifiable([
          for (final entry in entries)
            LeaderboardRowView(
              rank: entry.rank,
              player: entry.player,
              value: entry.score,
              unit: unit,
            ),
        ]);
        _state = LeaderboardState(rows: rows, unit: unit);
        notifyListeners();
        return Success(rows);
    }
  }

  /// The levels of [gameId], to choose which level's board to show.
  Future<Result<List<LevelSlotView>, AppError>> levels(GameId gameId) async {
    switch (await _levels.execute(GetLevelSelection(gameId))) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final slots):
        return Success(List.unmodifiable(slots.map(LevelSlotView.of)));
    }
  }
}
