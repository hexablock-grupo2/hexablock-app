import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/common/app_error.dart';
import 'package:hexablock_app/adapters/presentation/common/result.dart';
import 'package:hexablock_app/adapters/presentation/result/game_result_view.dart';
import 'package:hexablock_app/adapters/presentation/result/result_view_model.dart';

void main() {
  test('should_summarise_score_stars_and_next_level_when_level_is_won', () {
    // Arrange
    const viewModel = ResultViewModel(
      GameResultView(
        variantId: 'hexa-fit',
        levelId: 'hexa-fit-04',
        victory: true,
        score: 120,
        stars: 2,
        nextLevelId: 'hexa-fit-05',
      ),
    );

    // Act
    final summary = viewModel.summary();

    // Assert
    expect(summary.victory, isTrue);
    expect(summary.score, 120);
    expect(summary.stars, 2);
    expect(summary.hasNextLevel, isTrue);
  });

  test('should_have_no_next_level_when_endless_game_is_won', () {
    // Arrange
    const viewModel = ResultViewModel(
      GameResultView(variantId: 'hexa-merge', victory: true, score: 2048),
    );

    // Act
    final summary = viewModel.summary();

    // Assert
    expect(summary.hasNextLevel, isFalse);
    expect(summary.stars, isNull);
  });

  test('should_have_no_next_level_when_game_is_lost', () {
    // Arrange
    const viewModel = ResultViewModel(
      GameResultView(
        variantId: 'hexa-fit',
        levelId: 'hexa-fit-04',
        victory: false,
        score: 40,
        stars: 0,
        nextLevelId: 'hexa-fit-05',
      ),
    );

    // Act
    final summary = viewModel.summary();

    // Assert
    expect(summary.victory, isFalse);
    expect(summary.hasNextLevel, isFalse);
  });

  test('should_refuse_next_level_when_there_is_none', () async {
    // Arrange
    const viewModel = ResultViewModel(
      GameResultView(
        variantId: 'hexa-sort',
        levelId: 'hexa-sort-10',
        victory: true,
        score: 300,
        stars: 3,
      ),
    );

    // Act
    final result = await viewModel.nextLevel();

    // Assert
    expect(
      (result as Failure<void, AppError>).error.code,
      ResultErrorCodes.noNextLevel,
    );
  });

  test('should_allow_retry_and_new_game_when_asked', () async {
    // Arrange
    const viewModel = ResultViewModel(
      GameResultView(variantId: 'hexa-lines', victory: false, score: 90),
    );

    // Act
    final retry = await viewModel.retry();
    final newGame = await viewModel.newGame();

    // Assert
    expect(retry.isSuccess(), isTrue);
    expect(newGame.isSuccess(), isTrue);
  });
}
