import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

import '../../support/results.dart';

/// What every [IKeyValueStore] must do, whatever keeps the texts.
///
/// [create] gives a store with nothing saved. [createBroken] gives one whose
/// device fails at every call.
void keyValueStoreContract({
  required IKeyValueStore Function() create,
  required IKeyValueStore Function() createBroken,
}) {
  test('should_read_back_the_text_when_it_was_written', () async {
    // Arrange
    final store = create();
    valueOf(await store.write('settings', '{"language":"es"}'));

    // Act
    final read = valueOf(await store.read('settings'));

    // Assert
    expect(read, const Optional.of('{"language":"es"}'));
  });

  test('should_read_empty_when_nothing_was_written_under_the_key', () async {
    // Arrange
    final store = create();

    // Act
    final read = valueOf(await store.read('missing'));

    // Assert
    expect(read, const Optional<String>.empty());
  });

  test('should_replace_the_text_when_the_key_is_written_again', () async {
    // Arrange
    final store = create();
    valueOf(await store.write('key', 'first'));

    // Act
    valueOf(await store.write('key', 'second'));

    // Assert
    expect(valueOf(await store.read('key')), const Optional.of('second'));
  });

  test('should_read_empty_when_the_key_was_deleted', () async {
    // Arrange
    final store = create();
    valueOf(await store.write('key', 'text'));

    // Act
    valueOf(await store.delete('key'));

    // Assert
    expect(valueOf(await store.read('key')), const Optional<String>.empty());
  });

  test('should_succeed_when_the_deleted_key_has_nothing', () async {
    // Arrange
    final store = create();

    // Act
    final result = await store.delete('missing');

    // Assert
    expect(result.isSuccess, isTrue);
  });

  test('should_list_every_key_when_several_were_written', () async {
    // Arrange
    final store = create();
    valueOf(await store.write('a', '1'));
    valueOf(await store.write('b', '2'));

    // Act
    final keys = valueOf(await store.keys());

    // Assert
    expect(keys, unorderedEquals(['a', 'b']));
  });

  test(
    'should_fail_with_unreadable_data_when_the_device_cannot_read',
    () async {
      // Arrange
      final store = createBroken();

      // Act
      final read = await store.read('key');
      final keys = await store.keys();

      // Assert
      expect(errorOf(read), AdapterErrors.unreadableData);
      expect(errorOf(keys), AdapterErrors.unreadableData);
    },
  );

  test(
    'should_fail_with_storage_unavailable_when_the_device_cannot_write',
    () async {
      // Arrange
      final store = createBroken();

      // Act
      final written = await store.write('key', 'text');
      final deleted = await store.delete('key');

      // Assert
      expect(errorOf(written), const AppError.storageUnavailable());
      expect(errorOf(deleted), const AppError.storageUnavailable());
    },
  );
}
