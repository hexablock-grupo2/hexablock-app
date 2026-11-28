import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_level_catalog.dart';
import 'package:hexablock_app/adapters/presentation/levels/level_select_view_model.dart';

class _ThrowingCatalog implements ILevelCatalog {
  @override
  Future<List<LevelSlotView>> levelsOf(String variantId) async =>
      throw Exception('offline');
}

void main() {
  test('should_expose_levels_in_order_when_catalog_loads', () async {
    // Arrange
    final viewModel = LevelSelectViewModel(
      variantId: 'hexa-fit',
      catalog: const FakeLevelCatalog(),
    );

    // Act
    await viewModel.load();

    // Assert
    final state = viewModel.state as LevelSelectLoaded;
    expect(state.slots.map((s) => s.number), List.generate(15, (i) => i + 1));
  });

  test('should_count_completed_levels_and_stars_when_loaded', () async {
    // Arrange
    final viewModel = LevelSelectViewModel(
      variantId: 'hexa-fit',
      catalog: const FakeLevelCatalog(),
    );

    // Act
    await viewModel.load();

    // Assert
    final state = viewModel.state as LevelSelectLoaded;
    expect(state.completedCount, 3);
    expect(state.starCount, 6);
    expect(state.maxStarCount, 45);
  });

  test('should_unlock_only_the_next_level_when_some_are_completed', () async {
    // Arrange
    final viewModel = LevelSelectViewModel(
      variantId: 'hexa-sort',
      catalog: const FakeLevelCatalog(),
    );

    // Act
    await viewModel.load();

    // Assert
    final slots = (viewModel.state as LevelSelectLoaded).slots;
    expect(slots, hasLength(10));
    expect(slots.where((s) => s.unlocked).map((s) => s.number), [1, 2, 3]);
  });

  test('should_expose_failure_when_catalog_throws', () async {
    // Arrange
    final viewModel = LevelSelectViewModel(
      variantId: 'hexa-fit',
      catalog: _ThrowingCatalog(),
    );

    // Act
    await viewModel.load();

    // Assert
    expect(viewModel.state, isA<LevelSelectFailed>());
  });
}
