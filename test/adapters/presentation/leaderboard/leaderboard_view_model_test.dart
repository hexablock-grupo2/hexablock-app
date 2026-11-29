import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/common/app_error.dart';
import 'package:hexablock_app/adapters/presentation/common/result.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_leaderboard_gateway.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_level_catalog.dart';
import 'package:hexablock_app/adapters/presentation/leaderboard/leaderboard_view_model.dart';
import 'package:hexablock_app/adapters/presentation/levels/level_select_view_model.dart';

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
      levelCatalog: const FakeLevelCatalog(),
      gateway: gateway,
    );

void main() {
  test('should_ask_for_overall_table_when_no_level_is_given', () async {
    // Arrange
    final gateway = _SpyGateway();
    final viewModel = _viewModel(gateway);

    // Act
    final result = await viewModel.load('hexa-lines', null);

    // Assert
    expect(result.isSuccess(), isTrue);
    expect(gateway.requests, [('hexa-lines', null)]);
  });

  test('should_ask_for_the_level_table_when_a_level_is_given', () async {
    // Arrange
    final gateway = _SpyGateway();
    final viewModel = _viewModel(gateway);

    // Act
    await viewModel.load('hexa-sort', 'hexa-sort-03');

    // Assert
    expect(gateway.requests.last, ('hexa-sort', 'hexa-sort-03'));
  });

  test('should_list_the_levels_when_game_is_level_based', () async {
    // Arrange
    final viewModel = _viewModel(_SpyGateway());

    // Act
    final result = await viewModel.levels('hexa-fit');

    // Assert
    expect(
      (result as Success<List<LevelSlotView>, AppError>).value,
      hasLength(15),
    );
  });

  test('should_fail_when_gateway_throws', () async {
    // Arrange
    final viewModel = _viewModel(_SpyGateway()..fail = true);

    // Act
    final result = await viewModel.load('hexa-fit', null);

    // Assert
    expect(
      (result as Failure<List<LeaderboardEntryView>, AppError>).error.code,
      LeaderboardErrorCodes.unavailable,
    );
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
