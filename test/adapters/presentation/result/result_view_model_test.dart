import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/result/game_result_view.dart';
import 'package:hexablock_app/adapters/presentation/result/result_view_model.dart';

void main() {
  test('should_offer_next_level_when_level_is_won_and_another_exists', () {
    // Arrange
    const result = GameResultView(
      variantId: 'hexa-fit',
      levelId: 'hexa-fit-04',
      victory: true,
      score: 120,
      stars: 2,
      nextLevelId: 'hexa-fit-05',
    );

    // Act
    final summary = const ResultViewModel(result).summary;

    // Assert
    expect(summary.primaryAction, ResultAction.nextLevel);
    expect(summary.stars, 2);
  });

  test('should_offer_new_game_when_endless_game_is_won', () {
    // Arrange
    const result = GameResultView(
      variantId: 'hexa-merge',
      victory: true,
      score: 2048,
    );

    // Act
    final summary = const ResultViewModel(result).summary;

    // Assert
    expect(summary.primaryAction, ResultAction.newGame);
    expect(summary.stars, isNull);
  });

  test('should_offer_new_game_when_last_level_is_won', () {
    // Arrange
    const result = GameResultView(
      variantId: 'hexa-sort',
      levelId: 'hexa-sort-10',
      victory: true,
      score: 300,
      stars: 3,
    );

    // Act
    final summary = const ResultViewModel(result).summary;

    // Assert
    expect(summary.primaryAction, ResultAction.newGame);
  });

  test('should_offer_retry_when_game_is_lost', () {
    // Arrange
    const result = GameResultView(
      variantId: 'hexa-fit',
      levelId: 'hexa-fit-04',
      victory: false,
      score: 40,
      stars: 0,
      nextLevelId: 'hexa-fit-05',
    );

    // Act
    final summary = const ResultViewModel(result).summary;

    // Assert
    expect(summary.primaryAction, ResultAction.retry);
    expect(summary.victory, isFalse);
  });
}
