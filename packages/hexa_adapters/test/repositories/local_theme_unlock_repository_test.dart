import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/in_memory_key_value_store.dart';

void main() {
  late InMemoryKeyValueStore store;
  late LocalThemeUnlockRepository repository;

  setUp(() {
    store = InMemoryKeyValueStore();
    repository = LocalThemeUnlockRepository(store);
  });

  group('LocalThemeUnlockRepository', () {
    test('should_answer_empty_set_when_nothing_is_saved', () async {
      // Arrange / Act
      final result = await repository.loadUnlocked();

      // Assert
      expect(valueOf(result), isEmpty);
    });

    test('should_load_the_same_unlocked_themes_when_saved', () async {
      // Arrange
      await mustSucceed(repository.saveUnlocked({'paper', 'neon'}));

      // Act
      final result = await LocalThemeUnlockRepository(store).loadUnlocked();

      // Assert
      expect(valueOf(result), {'paper', 'neon'});
    });

    test('should_fail_with_unreadable_when_saved_data_is_corrupt', () async {
      // Arrange
      await mustSucceed(repository.saveUnlocked({'paper'}));
      store.corruptAll('{broken');

      // Act
      final result = await repository.loadUnlocked();

      // Assert
      expect(errorOf(result), AdapterErrors.unreadableData);
    });

    test(
      'should_fail_with_unreadable_when_unlocked_field_is_not_a_list',
      () async {
        // Arrange
        await mustSucceed(
          store.write('unlocked_themes', '{"unlocked": "paper"}'),
        );

        // Act
        final result = await repository.loadUnlocked();

        // Assert
        expect(errorOf(result), AdapterErrors.unreadableData);
      },
    );

    test(
      'should_fail_with_storage_unavailable_when_device_cannot_write',
      () async {
        // Arrange
        store.failWrites = true;

        // Act
        final result = await repository.saveUnlocked({'paper'});

        // Assert
        expect(errorOf(result), const AppError.storageUnavailable());
      },
    );
  });
}
