import '../home/variant_card_view.dart';
import '../home/variant_catalog.dart';
import '../levels/level_select_view_model.dart';
import '../observable_view_model.dart';

final class LeaderboardEntryView {
  const LeaderboardEntryView({
    required this.rank,
    required this.player,
    required this.score,
  });

  final int rank;
  final String player;
  final int score;
}

/// Port: global leaderboard by game and, for level-based games, by level
/// (backend §5.2.3, v0 `ILeaderboardGateway`). Fake until HTTP is approved.
abstract interface class ILeaderboardGateway {
  Future<List<LeaderboardEntryView>> top(String variantId, {String? levelId});
}

sealed class LeaderboardState {
  const LeaderboardState();
}

final class LeaderboardLoading extends LeaderboardState {
  const LeaderboardLoading();
}

final class LeaderboardLoaded extends LeaderboardState {
  const LeaderboardLoaded(this.entries);

  final List<LeaderboardEntryView> entries;
}

final class LeaderboardFailed extends LeaderboardState {
  const LeaderboardFailed();
}

/// Leaderboard view model: pick a game and, if it has levels, a level or
/// the overall table.
class LeaderboardViewModel extends ObservableViewModel {
  LeaderboardViewModel({
    required this.variants,
    required this.levels,
    required this.gateway,
  });

  final IVariantCatalog variants;
  final ILevelCatalog levels;
  final ILeaderboardGateway gateway;

  List<VariantCardView> _games = const [];
  String? _selectedGame;
  List<LevelSlotView> _levelOptions = const [];
  String? _selectedLevel;
  LeaderboardState _state = const LeaderboardLoading();

  List<VariantCardView> get games => _games;
  String? get selectedGame => _selectedGame;

  /// Levels to filter by; empty for endless games (Hexa Lines, Hexa Merge).
  List<LevelSlotView> get levelOptions => _levelOptions;

  /// Null means the overall table of the game.
  String? get selectedLevel => _selectedLevel;
  LeaderboardState get state => _state;

  /// Loads the games and shows the first one.
  Future<void> load() async {
    try {
      _games = List.unmodifiable(await variants.loadVariants());
    } on Exception {
      _setState(const LeaderboardFailed());
      return;
    }
    if (_games.isEmpty) {
      _setState(const LeaderboardLoaded([]));
      return;
    }
    await selectGame(_games.first.id);
  }

  Future<void> selectGame(String variantId) async {
    final game = _games.firstWhere((g) => g.id == variantId);
    _selectedGame = variantId;
    _selectedLevel = null;
    _levelOptions = const [];
    _setState(const LeaderboardLoading());
    try {
      if (game.hasLevels) {
        _levelOptions = List.unmodifiable(await levels.levelsOf(variantId));
      }
    } on Exception {
      _setState(const LeaderboardFailed());
      return;
    }
    await _refresh();
  }

  /// [levelId] null shows the overall table of the selected game.
  Future<void> selectLevel(String? levelId) async {
    _selectedLevel = levelId;
    await _refresh();
  }

  Future<void> _refresh() async {
    final game = _selectedGame;
    if (game == null) return;
    _setState(const LeaderboardLoading());
    try {
      final entries = await gateway.top(game, levelId: _selectedLevel);
      _setState(LeaderboardLoaded(List.unmodifiable(entries)));
    } on Exception {
      _setState(const LeaderboardFailed());
    }
  }

  void _setState(LeaderboardState next) {
    _state = next;
    notify();
  }
}
