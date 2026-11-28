import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/board_view.dart';
import 'package:hexablock_app/adapters/presentation/home/home_view_model.dart';
import 'package:hexablock_app/adapters/presentation/home/variant_card_view.dart';
import 'package:hexablock_app/adapters/presentation/home/variant_catalog.dart';

class _StubCatalog implements IVariantCatalog {
  _StubCatalog(this.results);

  /// One entry per call: a list to return or an exception to throw.
  final List<Object> results;
  var _calls = 0;

  @override
  Future<List<VariantCardView>> loadVariants() async {
    final result = results[_calls++];
    if (result is Exception) throw result;
    return result as List<VariantCardView>;
  }
}

VariantCardView _card(String id) => VariantCardView(
  id: id,
  title: id.toUpperCase(),
  preview: const BoardView([]),
);

void main() {
  test('should_start_in_loading_state_when_created', () {
    // Arrange
    final catalog = _StubCatalog([]);

    // Act
    final viewModel = HomeViewModel(catalog);

    // Assert
    expect(viewModel.state, isA<HomeLoading>());
  });

  test('should_expose_variants_in_order_when_catalog_loads', () async {
    // Arrange
    final viewModel = HomeViewModel(
      _StubCatalog([
        [_card('hexa-lines'), _card('hexa-fit')],
      ]),
    );

    // Act
    await viewModel.load();

    // Assert
    final state = viewModel.state;
    expect(state, isA<HomeLoaded>());
    expect((state as HomeLoaded).variants.map((v) => v.id), [
      'hexa-lines',
      'hexa-fit',
    ]);
  });

  test('should_expose_failure_when_catalog_throws', () async {
    // Arrange
    final viewModel = HomeViewModel(_StubCatalog([Exception('no variants')]));

    // Act
    await viewModel.load();

    // Assert
    expect(viewModel.state, isA<HomeFailed>());
  });

  test('should_notify_loading_then_loaded_when_load_runs', () async {
    // Arrange
    final viewModel = HomeViewModel(
      _StubCatalog([
        [_card('hexa-lines')],
      ]),
    );
    final seen = <Type>[];
    viewModel.addListener(() => seen.add(viewModel.state.runtimeType));

    // Act
    await viewModel.load();

    // Assert
    expect(seen, [HomeLoading, HomeLoaded]);
  });

  test('should_show_variants_when_retry_succeeds_after_failure', () async {
    // Arrange
    final viewModel = HomeViewModel(
      _StubCatalog([
        Exception('offline'),
        [_card('hexa-merge')],
      ]),
    );
    await viewModel.load();

    // Act
    await viewModel.load();

    // Assert
    expect(viewModel.state, isA<HomeLoaded>());
  });
}
