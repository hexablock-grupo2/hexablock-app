import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_variant_catalog.dart';

void main() {
  test('should_provide_the_four_statement_variants_when_loaded', () async {
    // Arrange
    const catalog = FakeVariantCatalog();

    // Act
    final variants = await catalog.loadVariants();

    // Assert
    expect(variants.map((v) => v.id), [
      'hexa-lines',
      'hexa-fit',
      'hexa-sort',
      'hexa-merge',
    ]);
  });

  test('should_use_radius_two_hexagon_when_building_previews', () async {
    // Arrange
    const catalog = FakeVariantCatalog();

    // Act
    final variants = await catalog.loadVariants();

    // Assert
    for (final variant in variants) {
      final cells = variant.preview.cells;
      expect(cells, hasLength(19), reason: variant.id);
      expect(
        cells.every((c) => [c.q, c.r, -c.q - c.r].every((v) => v.abs() <= 2)),
        isTrue,
        reason: variant.id,
      );
    }
  });
}
