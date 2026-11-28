import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_leaderboard_gateway.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_level_catalog.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_variant_catalog.dart';
import 'package:hexablock_app/adapters/presentation/leaderboard/leaderboard_view_model.dart';

/// Records what was asked and returns one entry per call.
class _SpyGateway implements ILeaderboardGateway {
  final List<(String, String?)> requests = [];
  bool fail = false;

  @override
  Future<List<LeaderboardEntryView>> top(
    String variantId, {
    String? levelId,
  }) async {
    if (fail) throw Exception('offline');
    requests.add((variantId, levelId));
    return [LeaderboardEntryView(rank: 1, player: variantId, score: 100)];
  }
}

LeaderboardViewModel _viewModel(ILeaderboardGateway gateway) =>
    LeaderboardViewModel(
      variants: const FakeVariantCatalog(),
      levels: const FakeLevelCatalog(),
      gateway: gateway,
    );

void main() {
  test('should_show_first_game_without_levels_when_loaded', () async {
    // Arrange
    final gateway = _SpyGateway();
    final viewModel = _viewModel(gateway);

    // Act
    await viewModel.load();

    // Assert
    expect(viewModel.selectedGame, 'hexa-lines');
    expect(viewModel.levelOptions, isEmpty);
    expect(gateway.requests, [('hexa-lines', null)]);
    expect(viewModel.state, isA<LeaderboardLoaded>());
  });

  test(
    'should_offer_levels_and_overall_table_when_level_game_is_chosen',
    () async {
      // Arrange
      final gateway = _SpyGateway();
      final viewModel = _viewModel(gateway);
      await viewModel.load();

      // Act
      await viewModel.selectGame('hexa-fit');

      // Assert
      expect(viewModel.levelOptions, hasLength(15));
      expect(viewModel.selectedLevel, isNull);
      expect(gateway.requests.last, ('hexa-fit', null));
    },
  );

  test('should_ask_for_the_level_table_when_a_level_is_chosen', () async {
    // Arrange
    final gateway = _SpyGateway();
    final viewModel = _viewModel(gateway);
    await viewModel.load();
    await viewModel.selectGame('hexa-sort');

    // Act
    await viewModel.selectLevel('hexa-sort-03');

    // Assert
    expect(gateway.requests.last, ('hexa-sort', 'hexa-sort-03'));
  });

  test('should_drop_level_filter_when_switching_to_an_endless_game', () async {
    // Arrange
    final gateway = _SpyGateway();
    final viewModel = _viewModel(gateway);
    await viewModel.load();
    await viewModel.selectGame('hexa-fit');
    await viewModel.selectLevel('hexa-fit-02');

    // Act
    await viewModel.selectGame('hexa-merge');

    // Assert
    expect(viewModel.levelOptions, isEmpty);
    expect(viewModel.selectedLevel, isNull);
    expect(gateway.requests.last, ('hexa-merge', null));
  });

  test('should_expose_failure_when_gateway_throws', () async {
    // Arrange
    final gateway = _SpyGateway()..fail = true;
    final viewModel = _viewModel(gateway);

    // Act
    await viewModel.load();

    // Assert
    expect(viewModel.state, isA<LeaderboardFailed>());
  });

  test('should_return_same_table_when_fake_is_asked_twice', () async {
    // Arrange
    const gateway = FakeLeaderboardGateway();

    // Act
    final first = await gateway.top('hexa-fit', levelId: 'hexa-fit-01');
    final second = await gateway.top('hexa-fit', levelId: 'hexa-fit-01');

    // Assert
    expect(first.map((e) => e.score), second.map((e) => e.score));
    expect(first.map((e) => e.rank), List.generate(10, (i) => i + 1));
  });
}
