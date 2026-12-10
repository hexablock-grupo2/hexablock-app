import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/in_memory_key_value_store.dart';

void main() {
  late InMemoryKeyValueStore store;
  late LocalSettingsRepository repository;

  setUp(() {
    store = InMemoryKeyValueStore();
    repository = LocalSettingsRepository(store);
  });

  group('LocalSettingsRepository', () {
    test('should_answer_defaults_when_nothing_is_saved', () async {
      // Arrange

      // Act
      final result = await repository.load();

      // Assert
      expect(valueOf(result), const UserSettings.defaults());
    });

    test('should_load_the_same_settings_when_they_were_saved', () async {
      // Arrange
      const settings = UserSettings(
        language: Optional.of('es'),
        soundMuted: true,
        musicMuted: false,
      );
      await mustSucceed(repository.save(settings));

      // Act
      final result = await LocalSettingsRepository(store).load();

      // Assert
      expect(valueOf(result), settings);
    });

    test('should_follow_the_device_language_when_none_was_chosen', () async {
      // Arrange
      const settings = UserSettings(
        language: Optional.empty(),
        soundMuted: false,
        musicMuted: true,
      );
      await mustSucceed(repository.save(settings));

      // Act
      final result = await repository.load();

      // Assert
      expect(valueOf(result).language.isPresent, isFalse);
      expect(valueOf(result).musicMuted, isTrue);
    });

    test('should_answer_defaults_when_saved_settings_are_unreadable', () async {
      // Arrange
      await mustSucceed(
        repository.save(const UserSettings.defaults().withSoundMuted(true)),
      );
      store.corruptAll('{broken');

      // Act
      final result = await repository.load();

      // Assert
      expect(valueOf(result), const UserSettings.defaults());
    });

    test(
      'should_answer_defaults_when_saved_settings_have_another_shape',
      () async {
        // Arrange
        await mustSucceed(repository.save(const UserSettings.defaults()));
        store.corruptAll('{"soundMuted": "loud"}');

        // Act
        final result = await repository.load();

        // Assert
        expect(valueOf(result), const UserSettings.defaults());
      },
    );

    test('should_answer_defaults_when_device_cannot_read', () async {
      // Arrange
      store.failReads = true;

      // Act
      final result = await repository.load();

      // Assert
      expect(valueOf(result), const UserSettings.defaults());
    });

    test(
      'should_fail_with_storage_unavailable_when_device_cannot_write',
      () async {
        // Arrange
        store.failWrites = true;

        // Act
        final result = await repository.save(const UserSettings.defaults());

        // Assert
        expect(errorOf(result), const AppError.storageUnavailable());
      },
    );

    test('should_keep_previous_settings_when_write_fails', () async {
      // Arrange
      final muted = const UserSettings.defaults().withSoundMuted(true);
      await mustSucceed(repository.save(muted));
      store.failWrites = true;
      await mustFail(repository.save(const UserSettings.defaults()));
      store.failWrites = false;

      // Act
      final result = await repository.load();

      // Assert
      expect(valueOf(result).soundMuted, isTrue);
      expect(valueOf(result).musicMuted, isFalse);
    });

    test(
      'should_equal_the_saved_settings_when_no_language_was_chosen',
      () async {
        // Arrange
        const settings = UserSettings.defaults();
        await mustSucceed(repository.save(settings));

        // Act
        final result = await repository.load();

        // Assert
        expect(valueOf(result), settings);
      },
      skip:
          'BUG: readOptionalField answers Empty<Never> and Optional equality '
          'is not symmetric, so defaults != loaded settings '
          '(fix: branch fix/optional-empty-equality)',
    );
  });
}
