import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_variant_catalog.dart';

void main() {
  test('should_register_the_four_statement_variants_in_order', () {
    // Arrange
    final catalog = fakeVariantCatalog();

    // Act
    final ids = catalog.all().map((v) => v.gameId());

    // Assert
    expect(ids, ['hexa-lines', 'hexa-fit', 'hexa-sort', 'hexa-merge']);
  });

  test('should_mark_only_fit_and_sort_as_level_based', () {
    // Arrange
    final catalog = fakeVariantCatalog();

    // Act
    final levelBased = [
      for (final v in catalog.all())
        if (v.hasLevels()) v.gameId(),
    ];

    // Assert
    expect(levelBased, ['hexa-fit', 'hexa-sort']);
  });

  test('should_use_radius_two_hexagon_when_building_previews', () {
    // Arrange
    final catalog = fakeVariantCatalog();

    // Act
    final previews = [for (final v in catalog.all()) v.preview()];

    // Assert
    for (final preview in previews) {
      expect(preview.cells, hasLength(19));
      expect(
        preview.cells.every(
          (c) => [c.q, c.r, -c.q - c.r].every((v) => v.abs() <= 2),
        ),
        isTrue,
      );
    }
  });

  test('should_create_a_new_game_for_the_variant_when_asked', () async {
    // Arrange
    final merge = fakeVariantCatalog().byId('hexa-merge')!;

    // Act
    final game = merge.createGameViewModel();
    final saved = await merge.hasSavedGame();

    // Assert
    expect(game.state.board.cells, isNotEmpty);
    expect(saved, isFalse);
  });
}
