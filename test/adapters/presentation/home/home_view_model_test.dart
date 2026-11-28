import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/board_view.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_variant_catalog.dart';
import 'package:hexablock_app/adapters/presentation/home/home_view_model.dart';
import 'package:hexablock_app/adapters/presentation/home/variant_catalog.dart';

FakePlayableVariant _variant(String id) => FakePlayableVariant(
  id: id,
  name: id.toUpperCase(),
  board: const BoardView([]),
);

void main() {
  test('should_list_games_in_registration_order_when_asked', () {
    // Arrange
    final catalog = VariantCatalog()
      ..register(_variant('hexa-lines'))
      ..register(_variant('hexa-fit'));
    final viewModel = HomeViewModel(catalog: catalog);

    // Act
    final games = viewModel.games();

    // Assert
    expect(games.map((g) => g.gameId()), ['hexa-lines', 'hexa-fit']);
  });

  test('should_succeed_when_home_opens', () async {
    // Arrange
    final viewModel = HomeViewModel(catalog: VariantCatalog());

    // Act
    final result = await viewModel.open();

    // Assert
    expect(result.isSuccess(), isTrue);
  });
}
