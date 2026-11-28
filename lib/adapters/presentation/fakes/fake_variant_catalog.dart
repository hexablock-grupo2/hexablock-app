// FAKE DATA: the four games with hand-made preview boards that imitate the
// statement mockups, and fake games behind them. Replace with the real
// PlayableVariant registrations when the engine exists.

import '../board_view.dart';
import '../game/game_view_model.dart';
import '../home/playable_variant.dart';
import '../home/variant_catalog.dart';
import 'fake_boards.dart';
import 'fake_game_view_model.dart';

/// [IPlayableVariant] over fixed data. Its games come from [games], by
/// default the [FakeGameViewModel] of the variant.
class FakePlayableVariant implements IPlayableVariant {
  FakePlayableVariant({
    required this.id,
    required this.name,
    required this.board,
    this.levelBased = false,
    GameViewModelFactory? games,
  }) : _games = games ?? FakeGameViewModel.forVariant;

  final String id;
  final String name;
  final BoardView board;
  final bool levelBased;
  final GameViewModelFactory _games;

  @override
  String gameId() => id;

  @override
  bool hasLevels() => levelBased;

  /// The fake games save nothing.
  @override
  Future<bool> hasSavedGame() async => false;

  @override
  IGameViewModel createGameViewModel() => _games(id);

  @override
  String title() => name;

  @override
  BoardView preview() => board;
}

/// Catalog with the four statement variants. [games] replaces the fake game
/// of every variant (tests use it for short games).
VariantCatalog fakeVariantCatalog({GameViewModelFactory? games}) {
  final catalog = VariantCatalog();
  for (final variant in _variants(games)) {
    catalog.register(variant);
  }
  return catalog;
}

List<IPlayableVariant> _variants(GameViewModelFactory? games) => [
  FakePlayableVariant(
    games: games,
    id: 'hexa-lines',
    name: 'HEXA LINES',
    board: fakeHexagon(
      colors: {
        (-2, 0): 'orange',
        (-1, 0): 'orange',
        (0, 0): 'orange',
        (1, 0): 'orange',
        (2, 0): 'orange',
        (0, -2): 'purple',
        (1, -2): 'blue',
        (-1, 2): 'red',
        (1, 1): 'green',
      },
    ),
  ),
  FakePlayableVariant(
    games: games,
    id: 'hexa-fit',
    name: 'HEXA FIT',
    levelBased: true,
    board: fakeHexagon(
      colors: {
        (0, -2): 'red',
        (1, -2): 'red',
        (2, -2): 'red',
        (-1, 1): 'blue',
        (-2, 2): 'blue',
        (-1, 2): 'blue',
        (0, 0): 'green',
        (1, 0): 'green',
      },
    ),
  ),
  FakePlayableVariant(
    games: games,
    id: 'hexa-sort',
    name: 'HEXA SORT',
    levelBased: true,
    board: fakeHexagon(
      stacks: {
        (0, -1): ['purple', 'red', 'red'],
        (1, -1): ['blue', 'blue', 'blue', 'blue'],
        (0, 0): ['red', 'green', 'green'],
        (-1, 1): ['orange', 'orange'],
        (1, 0): ['green', 'green', 'green'],
      },
    ),
  ),
  FakePlayableVariant(
    games: games,
    id: 'hexa-merge',
    name: 'HEXA MERGE',
    board: fakeHexagon(
      numbers: {
        (0, -2): 4,
        (2, -2): 2,
        (0, -1): 8,
        (-2, 0): 8,
        (-1, 0): 32,
        (0, 0): 64,
        (1, 0): 32,
        (2, 0): 4,
        (0, 1): 16,
        (-2, 2): 128,
      },
    ),
  ),
];
