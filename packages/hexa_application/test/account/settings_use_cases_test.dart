import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../support/fake_server_ports.dart';
import '../support/result_reading.dart';

void main() {
  const storageDown = AppError.storageUnavailable();

  late InMemorySettingsRepository settings;
  late SpyAudioControl audio;

  setUp(() {
    settings = InMemorySettingsRepository();
    audio = SpyAudioControl();
  });

  group('SetSoundMutedUseCase', () {
    test('should_save_then_apply_when_sound_is_muted', () async {
      // Arrange
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(true));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.soundMuted, isTrue);
      expect(audio.soundMuted, isTrue);
    });

    test('should_not_apply_when_saving_fails', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(true));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.soundMuted, isNull);
      expect(settings.settings.soundMuted, isFalse);
    });

    test('should_not_apply_when_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(true));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.soundMuted, isNull);
    });

    test('should_keep_music_setting_when_sound_is_muted', () async {
      // Arrange
      settings.settings = const UserSettings.defaults().withMusicMuted(true);
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(true));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.musicMuted, isTrue);
      expect(audio.musicMuted, isNull);
    });

    test('should_unmute_when_sound_was_muted', () async {
      // Arrange
      settings.settings = const UserSettings.defaults().withSoundMuted(true);
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(false));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.soundMuted, isFalse);
      expect(audio.soundMuted, isFalse);
    });
  });

  group('SetMusicMutedUseCase', () {
    test(
      'should_mute_music_without_touching_sound_when_music_is_muted',
      () async {
        // Arrange
        final useCase = SetMusicMutedUseCase(settings, audio);

        // Act
        final result = await useCase.execute(const SetMusicMuted(true));

        // Assert
        expect(result.isSuccess, isTrue);
        expect(settings.settings.musicMuted, isTrue);
        expect(settings.settings.soundMuted, isFalse);
        expect(audio.musicMuted, isTrue);
        expect(audio.soundMuted, isNull);
      },
    );

    test('should_not_apply_when_saving_fails', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = SetMusicMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetMusicMuted(true));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.musicMuted, isNull);
    });

    test('should_not_apply_when_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = SetMusicMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetMusicMuted(true));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.musicMuted, isNull);
    });
  });

  group('SetSoundVolumeUseCase', () {
    test('should_apply_after_saving_when_the_volume_changes', () async {
      // Arrange
      final useCase = SetSoundVolumeUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundVolume(40));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.soundVolume, 40);
      expect(audio.soundVolume, 40);
      expect(audio.musicVolume, isNull);
    });

    test('should_keep_the_volume_within_range_when_it_is_too_high', () async {
      // Arrange
      final useCase = SetSoundVolumeUseCase(settings, audio);

      // Act
      await useCase.execute(const SetSoundVolume(250));

      // Assert
      expect(settings.settings.soundVolume, 100);
      expect(audio.soundVolume, 100);
    });

    test('should_change_nothing_when_saving_fails', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = SetSoundVolumeUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundVolume(40));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.soundVolume, isNull);
      expect(settings.settings.soundVolume, 100);
    });

    test('should_change_nothing_when_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = SetSoundVolumeUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundVolume(40));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.soundVolume, isNull);
    });
  });

  group('SetMusicVolumeUseCase', () {
    test('should_apply_after_saving_when_the_volume_changes', () async {
      // Arrange
      final useCase = SetMusicVolumeUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetMusicVolume(30));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.musicVolume, 30);
      expect(audio.musicVolume, 30);
      expect(audio.soundVolume, isNull);
    });

    test('should_keep_the_volume_within_range_when_it_is_negative', () async {
      // Arrange
      final useCase = SetMusicVolumeUseCase(settings, audio);

      // Act
      await useCase.execute(const SetMusicVolume(-5));

      // Assert
      expect(settings.settings.musicVolume, 0);
      expect(audio.musicVolume, 0);
    });

    test('should_change_nothing_when_saving_fails', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = SetMusicVolumeUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetMusicVolume(30));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.musicVolume, isNull);
      expect(settings.settings.musicVolume, 70);
    });
  });

  group('ChooseMusicUseCase', () {
    test('should_apply_after_saving_when_a_track_is_chosen', () async {
      // Arrange
      final useCase = ChooseMusicUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const ChooseMusic('piano'));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.musicTrack, 'piano');
      expect(audio.musicTrack, 'piano');
    });

    test('should_change_nothing_when_saving_fails', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = ChooseMusicUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const ChooseMusic('piano'));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.musicTrack, isNull);
      expect(settings.settings.musicTrack, 'guitar');
    });

    test('should_keep_the_volumes_when_a_track_is_chosen', () async {
      // Arrange
      settings.settings = const UserSettings.defaults()
          .withSoundVolume(20)
          .withMusicVolume(30);
      final useCase = ChooseMusicUseCase(settings, audio);

      // Act
      await useCase.execute(const ChooseMusic('uke'));

      // Assert
      expect(settings.settings.soundVolume, 20);
      expect(settings.settings.musicVolume, 30);
    });
  });

  group('ChooseThemeUseCase', () {
    test('should_save_the_theme_when_one_is_chosen', () async {
      // Arrange
      settings.settings = const UserSettings.defaults()
          .withMusicTrack('piano')
          .withSoundMuted(true);
      final useCase = ChooseThemeUseCase(settings);

      // Act
      final result = await useCase.execute(const ChooseTheme('paper'));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(
        settings.settings,
        const UserSettings.defaults()
            .withMusicTrack('piano')
            .withSoundMuted(true)
            .withTheme('paper'),
      );
    });

    test('should_keep_the_theme_when_saving_fails', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = ChooseThemeUseCase(settings);

      // Act
      final result = await useCase.execute(const ChooseTheme('paper'));

      // Assert
      expect(errorOf(result), storageDown);
      expect(settings.settings.theme, 'default');
    });

    test('should_fail_when_the_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = ChooseThemeUseCase(settings);

      // Act
      final result = await useCase.execute(const ChooseTheme('paper'));

      // Assert
      expect(errorOf(result), storageDown);
    });
  });

  group('settings that change one after another', () {
    // should_keep_volumes_and_track_when_another_setting_changes
    test(
      'should_keep_volumes_and_track_when_another_setting_changes',
      () async {
        // Arrange
        settings.settings = const UserSettings.defaults()
            .withSoundVolume(30)
            .withMusicVolume(20)
            .withMusicTrack('piano');

        // Act
        await ChangeLanguageUseCase(settings)
            .execute(const ChangeLanguage(Optional.of('es')));
        await SetSoundMutedUseCase(
          settings,
          audio,
        ).execute(const SetSoundMuted(true));
        await SetMusicMutedUseCase(
          settings,
          audio,
        ).execute(const SetMusicMuted(true));

        // Assert
        expect(settings.settings.soundVolume, 30);
        expect(settings.settings.musicVolume, 20);
        expect(settings.settings.musicTrack, 'piano');
        expect(settings.settings.language, const Optional.of('es'));
        expect(settings.settings.soundMuted, isTrue);
        expect(settings.settings.musicMuted, isTrue);
      },
    );

    test(
      'should_keep_every_value_when_volumes_and_a_mute_are_queued',
      () async {
        // Arrange
        settings.settings = const UserSettings.defaults().withMusicTrack(
          'piano',
        );

        // Act
        await SetSoundVolumeUseCase(
          settings,
          audio,
        ).execute(const SetSoundVolume(30));
        await SetSoundMutedUseCase(
          settings,
          audio,
        ).execute(const SetSoundMuted(true));
        await SetMusicVolumeUseCase(
          settings,
          audio,
        ).execute(const SetMusicVolume(20));

        // Assert
        expect(settings.settings.soundVolume, 30);
        expect(settings.settings.soundMuted, isTrue);
        expect(settings.settings.musicVolume, 20);
        expect(settings.settings.musicTrack, 'piano');
      },
    );
  });

  group('UserSettings', () {
    test('should_use_the_usual_values_when_built_with_defaults', () {
      // Arrange / Act
      const settings = UserSettings.defaults();

      // Assert
      expect(settings.soundVolume, 100);
      expect(settings.musicVolume, 70);
      expect(settings.musicTrack, 'guitar');
      expect(settings.theme, 'default');
    });

    test('should_differ_when_only_the_theme_differs', () {
      // Arrange
      const a = UserSettings.defaults();

      // Act
      final b = a.withTheme('paper');

      // Assert
      expect(a == b, isFalse);
      expect(b.hashCode == a.hashCode, isFalse);
    });

    test('should_differ_when_only_the_track_differs', () {
      // Arrange
      const a = UserSettings.defaults();

      // Act
      final b = a.withMusicTrack('piano');

      // Assert
      expect(a == b, isFalse);
      expect(b.hashCode == a.hashCode, isFalse);
    });
  });

  group('ChangeLanguageUseCase', () {
    test('should_save_language_when_player_chooses_one', () async {
      // Arrange
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.of('es')),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.language, const Optional.of('es'));
    });

    test('should_follow_the_device_when_language_is_cleared', () async {
      // Arrange
      settings.settings = const UserSettings.defaults().withLanguage(
        const Optional.of('en'),
      );
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.empty()),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.language, const Optional<String>.empty());
    });

    test('should_keep_mute_settings_when_language_changes', () async {
      // Arrange
      settings.settings = const UserSettings.defaults().withSoundMuted(true);
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.of('en')),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.soundMuted, isTrue);
    });

    test('should_fail_when_language_cannot_be_saved', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.of('es')),
      );

      // Assert
      expect(errorOf(result), storageDown);
    });

    test('should_fail_when_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.of('es')),
      );

      // Assert
      expect(errorOf(result), storageDown);
    });
  });

  group('GetUserSettingsUseCase', () {
    test('should_answer_defaults_when_nothing_is_saved', () async {
      // Arrange
      final useCase = GetUserSettingsUseCase(settings);

      // Act
      final result = await useCase.execute(const GetUserSettings());

      // Assert
      expect(valueOf(result), const UserSettings.defaults());
    });

    test('should_answer_saved_settings_when_player_changed_them', () async {
      // Arrange
      settings.settings = const UserSettings(
        language: Optional.of('es'),
        soundMuted: true,
        musicMuted: false,
      );
      final useCase = GetUserSettingsUseCase(settings);

      // Act
      final result = await useCase.execute(const GetUserSettings());

      // Assert
      expect(valueOf(result).language, const Optional.of('es'));
      expect(valueOf(result).soundMuted, isTrue);
    });

    test('should_fail_when_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = GetUserSettingsUseCase(settings);

      // Act
      final result = await useCase.execute(const GetUserSettings());

      // Assert
      expect(errorOf(result), storageDown);
    });
  });
}
