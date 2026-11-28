import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/board_view.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_variant_catalog.dart';
import 'package:hexablock_app/adapters/presentation/home/variant_catalog.dart';

FakePlayableVariant _variant(String id) =>
    FakePlayableVariant(id: id, name: id, board: const BoardView([]));

void main() {
  test('should_find_variant_by_id_when_it_is_registered', () {
    // Arrange
    final catalog = VariantCatalog()..register(_variant('hexa-sort'));

    // Act
    final found = catalog.byId('hexa-sort');

    // Assert
    expect(found?.gameId(), 'hexa-sort');
  });

  test('should_return_null_when_variant_is_not_registered', () {
    // Arrange
    final catalog = VariantCatalog()..register(_variant('hexa-sort'));

    // Act
    final found = catalog.byId('hexa-fill');

    // Assert
    expect(found, isNull);
  });

  test('should_reject_variant_when_its_id_is_already_registered', () {
    // Arrange
    final catalog = VariantCatalog()..register(_variant('hexa-fit'));

    // Act
    void act() => catalog.register(_variant('hexa-fit'));

    // Assert
    expect(act, throwsArgumentError);
    expect(catalog.all(), hasLength(1));
  });
}
