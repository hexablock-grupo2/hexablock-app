import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/common/app_error.dart';
import 'package:hexablock_app/adapters/presentation/common/result.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_level_catalog.dart';
import 'package:hexablock_app/adapters/presentation/levels/level_select_view_model.dart';

class _ThrowingCatalog implements ILevelCatalog {
  @override
  Future<List<LevelSlotView>> levelsOf(String variantId) async =>
      throw Exception('offline');
}

List<LevelSlotView> _value(Result<List<LevelSlotView>, AppError> result) =>
    (result as Success<List<LevelSlotView>, AppError>).value;

void main() {
  test('should_return_levels_in_order_when_catalog_has_them', () async {
    // Arrange
    final viewModel = LevelSelectViewModel(catalog: const FakeLevelCatalog());

    // Act
    final result = await viewModel.slots('hexa-fit');

    // Assert
    expect(_value(result).map((s) => s.order), List.generate(15, (i) => i + 1));
  });

  test('should_count_completed_levels_and_stars_when_summarised', () async {
    // Arrange
    final viewModel = LevelSelectViewModel(catalog: const FakeLevelCatalog());
    final slots = _value(await viewModel.slots('hexa-fit'));

    // Act
    final summary = (slots.completedCount, slots.starCount, slots.maxStarCount);

    // Assert
    expect(summary, (3, 6, 45));
  });

  test('should_unlock_only_the_next_level_when_some_are_completed', () async {
    // Arrange
    final viewModel = LevelSelectViewModel(catalog: const FakeLevelCatalog());

    // Act
    final result = await viewModel.slots('hexa-sort');

    // Assert
    final slots = _value(result);
    expect(slots, hasLength(10));
    expect(slots.where((s) => s.unlocked).map((s) => s.order), [1, 2, 3]);
  });

  test('should_fail_when_catalog_throws', () async {
    // Arrange
    final viewModel = LevelSelectViewModel(catalog: _ThrowingCatalog());

    // Act
    final result = await viewModel.slots('hexa-fit');

    // Assert
    expect(
      (result as Failure<List<LevelSlotView>, AppError>).error.code,
      LevelErrorCodes.levelsUnavailable,
    );
  });
}
