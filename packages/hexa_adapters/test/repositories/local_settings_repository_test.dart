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

    // should_keep_the_mutes_when_the_saved_file_is_old
    test('should_keep_the_mutes_when_the_saved_file_is_old', () async {
      // Arrange: the exact file that version 1.0.0 wrote.
      await mustSucceed(
        store.write(
          'settings',
          '{"language":"es","soundMuted":true,"musicMuted":true}',
        ),
      );

      // Act
      final result = valueOf(await repository.load());

      // Assert
      expect(result.language, const Optional.of('es'));
      expect(result.soundMuted, isTrue);
      expect(result.musicMuted, isTrue);
      expect(result.soundVolume, 100);
      expect(result.musicVolume, 70);
      expect(result.musicTrack, 'guitar');
      expect(result.theme, 'default');
    });

    test('should_keep_everything_when_the_saved_file_has_no_theme', () async {
      // Arrange
      await mustSucceed(
        store.write(
          'settings',
          '{"language":"en","soundMuted":false,"musicMuted":true,'
              '"soundVolume":40,"musicVolume":20,"musicTrack":"piano"}',
        ),
      );

      // Act
      final result = valueOf(await repository.load());

      // Assert
      expect(
        result,
        const UserSettings(
          language: Optional.of('en'),
          soundMuted: false,
          musicMuted: true,
          soundVolume: 40,
          musicVolume: 20,
          musicTrack: 'piano',
        ),
      );
      expect(result.theme, 'default');
    });

    test('should_keep_the_rest_when_the_saved_theme_is_bad', () async {
      // Arrange
      await mustSucceed(
        store.write(
          'settings',
          '{"soundMuted":true,"musicMuted":false,"musicTrack":"uke",'
              '"theme":7}',
        ),
      );

      // Act
      final result = valueOf(await repository.load());

      // Assert
      expect(result.soundMuted, isTrue);
      expect(result.musicTrack, 'uke');
      expect(result.theme, 'default');
    });

    test('should_load_the_same_theme_when_it_was_saved', () async {
      // Arrange
      final settings = const UserSettings.defaults().withTheme('paper');
      await mustSucceed(repository.save(settings));

      // Act
      final result = await repository.load();

      // Assert
      expect(valueOf(result), settings);
    });

    // should_use_the_defaults_when_a_volume_is_not_a_number
    test('should_use_the_defaults_when_a_volume_is_not_a_number', () async {
      // Arrange
      await mustSucceed(
        store.write(
          'settings',
          '{"soundMuted":true,"musicMuted":false,'
              '"soundVolume":"loud","musicVolume":null,"musicTrack":7}',
        ),
      );

      // Act
      final result = valueOf(await repository.load());

      // Assert
      expect(result.soundMuted, isTrue);
      expect(result.soundVolume, 100);
      expect(result.musicVolume, 70);
      expect(result.musicTrack, 'guitar');
    });

    // should_keep_the_rest_when_a_new_setting_is_bad
    test('should_keep_the_rest_when_a_new_setting_is_bad', () async {
      // Arrange
      await mustSucceed(
        store.write(
          'settings',
          '{"language":"es","soundMuted":true,"musicMuted":false,'
              '"soundVolume":250,"musicVolume":-5,"musicTrack":7}',
        ),
      );

      // Act
      final result = valueOf(await repository.load());

      // Assert
      expect(result.soundMuted, isTrue);
      expect(result.musicMuted, isFalse);
      expect(result.language, const Optional.of('es'));
      expect(result.soundVolume, 100);
      expect(result.musicVolume, 0);
      expect(result.musicTrack, 'guitar');
    });

    test('should_keep_the_volume_within_range_when_the_file_is_odd', () async {
      // Arrange
      await mustSucceed(
        store.write(
          'settings',
          '{"soundMuted":false,"musicMuted":false,'
              '"soundVolume":900,"musicVolume":-4}',
        ),
      );

      // Act
      final result = valueOf(await repository.load());

      // Assert
      expect(result.soundVolume, 100);
      expect(result.musicVolume, 0);
    });

    test('should_load_the_same_volumes_when_they_were_saved', () async {
      // Arrange
      final settings = const UserSettings.defaults()
          .withSoundVolume(30)
          .withMusicVolume(0)
          .withMusicTrack('piano');
      await mustSucceed(repository.save(settings));

      // Act
      final result = await repository.load();

      // Assert
      expect(valueOf(result), settings);
    });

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
    );
  });
}
