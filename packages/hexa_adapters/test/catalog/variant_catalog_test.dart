import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_cell.dart';
import '../support/fake_game.dart';
import '../support/result_reading.dart';
import '../support/scripted_command.dart';
import '../support/test_clocks.dart';

PlayableVariant<FakeCell, FakeMove, FakeState> _variant(
  GameId gameId, {
  FakeGame? game,
}) => PlayableVariant(
  descriptor: fakeDescriptor(gameId: gameId),
  useCases: (game ?? FakeGame()).useCases(),
  cells: FakeCellMapper(),
  gestures: FakeGestureMapper(),
  panel: FakePanelMapper(),
  animations: const NoTurnAnimations(),
  hints: const NoIdleHint(),
  clock: FixedClock(DateTime.utc(2026, 12, 10)),
);

void main() {
  group('VariantCatalog', () {
    test('should_throw_when_registering_duplicate_game_id', () {
      // Arrange
      final catalog = VariantCatalog()..register(_variant(const GameId('a')));

      // Act
      void register() => catalog.register(_variant(const GameId('a')));

      // Assert
      expect(register, throwsArgumentError);
      expect(catalog.all(), hasLength(1));
    });

    test('should_list_variants_in_registration_order_when_all_is_called', () {
      // Arrange
      final catalog = VariantCatalog()
        ..register(_variant(const GameId('b')))
        ..register(_variant(const GameId('a')))
        ..register(_variant(const GameId('c')));

      // Act
      final ids = catalog.all().map((v) => v.descriptor().gameId.value);

      // Assert
      expect(ids, ['b', 'a', 'c']);
    });

    test(
      'should_not_change_the_catalog_when_the_listed_variants_are_edited',
      () {
        // Arrange
        final catalog = VariantCatalog()..register(_variant(const GameId('a')));

        // Act
        void edit() => catalog.all().add(_variant(const GameId('b')));

        // Assert
        expect(edit, throwsUnsupportedError);
        expect(catalog.all(), hasLength(1));
      },
    );

    test('should_find_variant_when_id_is_registered', () {
      // Arrange
      final variant = _variant(const GameId('a'));
      final catalog = VariantCatalog()
        ..register(_variant(const GameId('b')))
        ..register(variant);

      // Act
      final found = catalog.byId(const GameId('a'));

      // Assert
      expect(found, Optional<IPlayableVariant>.of(variant));
    });

    test('should_answer_empty_when_id_is_not_registered', () {
      // Arrange
      final catalog = VariantCatalog()..register(_variant(const GameId('a')));

      // Act
      final found = catalog.byId(const GameId('z'));

      // Assert
      expect(found.isPresent, isFalse);
    });
  });

  group('PlayableVariant', () {
    test('should_answer_true_when_a_game_is_saved', () async {
      // Arrange
      final variant = _variant(
        fakeGameId,
        game: FakeGame(
          getActive: ScriptedCommand.answering(
            Success(Optional.of(fakeResponse())),
          ),
        ),
      );

      // Act
      final saved = await variant.hasSavedGame();

      // Assert
      expect(valueOf(saved), isTrue);
    });

    test('should_answer_false_when_no_game_is_saved', () async {
      // Arrange
      final variant = _variant(fakeGameId);

      // Act
      final saved = await variant.hasSavedGame();

      // Assert
      expect(valueOf(saved), isFalse);
    });

    test(
      'should_fail_with_unreadable_data_when_saved_game_is_damaged',
      () async {
        // Arrange
        final variant = _variant(
          fakeGameId,
          game: FakeGame(
            getActive: ScriptedCommand.answering(
              const Failure(AdapterErrors.unreadableData),
            ),
          ),
        );

        // Act
        final saved = await variant.hasSavedGame();

        // Assert
        expect(errorOf(saved), AdapterErrors.unreadableData);
      },
    );

    test('should_build_independent_view_models_when_created_twice', () async {
      // Arrange
      final variant = _variant(fakeGameId);
      final first = variant.createGameViewModel();
      final second = variant.createGameViewModel();

      // Act
      await first.start(const Optional.empty());

      // Assert
      expect(first, isNot(same(second)));
      expect(first.state.board.cells, isNotEmpty);
      expect(second.state.board.cells, isEmpty);
    });

    test('should_describe_the_variant_when_descriptor_is_asked', () {
      // Arrange
      final variant = _variant(const GameId('hexa-test'));

      // Act
      final descriptor = variant.descriptor();

      // Assert
      expect(descriptor.gameId, const GameId('hexa-test'));
    });
  });
}
